require "net/http"
require "json"

class Championship
  class Syncer
    API_BASE = "https://api.football-data.org/v4"

    STATUS_MAP = {
      "SCHEDULED" => "scheduled",
      "TIMED"     => "scheduled",
      "IN_PLAY"   => "scheduled",
      "PAUSED"    => "scheduled",
      "FINISHED"  => "finished",
      "CANCELLED" => "cancelled",
      "POSTPONED" => "postponed"
    }.freeze

    def initialize(championship)
      @championship = championship
    end

    def call
      data = fetch_matches
      import(data["matches"] || [])
      @championship.update!(last_synced_at: Time.current, sync_error: nil)
    rescue => e
      @championship.update_columns(sync_error: e.message)
      raise
    end

    private

    def fetch_matches
      uri = URI("#{API_BASE}/competitions/#{@championship.api_id}/matches")
      req = Net::HTTP::Get.new(uri)
      req["X-Auth-Token"] = Rails.application.credentials.football_data_api_key!

      response = Net::HTTP.start(uri.hostname, uri.port, use_ssl: true) { |http| http.request(req) }
      raise "API error #{response.code}: #{response.body}" unless response.is_a?(Net::HTTPSuccess)

      JSON.parse(response.body)
    end

    def import(matches)
      matches.select { |m| m["matchday"] }.each do |m|
        round = find_or_create_round(m["matchday"])
        find_or_update_match(round, m)
      end
    end

    def find_or_create_round(matchday)
      @championship.rounds.find_or_create_by!(number: matchday)
    end

    def find_or_update_match(round, m)
      match = Match.find_or_initialize_by(api_id: m["id"].to_s)
      was_finished = match.persisted? && match.finished?

      match.assign_attributes(
        round:      round,
        home_team:  m.dig("homeTeam", "shortName") || m.dig("homeTeam", "name") || "TBD",
        away_team:  m.dig("awayTeam", "shortName") || m.dig("awayTeam", "name") || "TBD",
        starts_at:  Time.parse(m["utcDate"]),
        status:     STATUS_MAP.fetch(m["status"], "scheduled"),
        home_goals: m.dig("score", "fullTime", "home"),
        away_goals: m.dig("score", "fullTime", "away")
      )

      if match.new_record? || match.changed?
        unless match.save
          Rails.logger.warn "Championship::Syncer skipping api_id=#{m['id']}: #{match.errors.full_messages.join(', ')}"
          return
        end
      end

      ScoreCalculationJob.perform_later(match.id) if match.finished? && !was_finished
    end
  end
end
