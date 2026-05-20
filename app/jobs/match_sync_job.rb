class MatchSyncJob < ApplicationJob
  queue_as :default

  retry_on StandardError, wait: :polynomially_longer, attempts: 3

  def perform(championship_id = nil)
    if championship_id
      Championship.find(championship_id).sync!
    else
      Championship.where.not(api_id: nil).each(&:sync!)
    end
  end
end
