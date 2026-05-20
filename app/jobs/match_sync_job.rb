class MatchSyncJob < ApplicationJob
  queue_as :default

  def perform(championship_id)
    championship = Championship.find(championship_id)
    championship.sync!
  rescue => e
    championship&.update(sync_error: e.message)
  end
end
