class ProcessAttachmentJob < ApplicationJob
  queue_as :default

  PREVIEW_DIMENSIONS = [ 480, 480 ].freeze

  def perform(blob)
    return unless blob.image?

    blob.analyze if blob.metadata["width"].blank?
    variant = blob.variant(resize_to_limit: PREVIEW_DIMENSIONS)
    variant.processed

    blob.update_columns(metadata: blob.metadata.merge("previewed" => true))
  rescue ActiveStorage::FileNotFoundError, MiniMagick::Error => e
    Rails.logger.warn("Could not build preview for attachment #{blob.id}: #{e.message}")
  end
end
