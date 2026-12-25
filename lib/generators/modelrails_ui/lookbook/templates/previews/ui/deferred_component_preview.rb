# frozen_string_literal: true

module UI
  # # Deferred
  #
  # A part of a page that loads after the rest, in a Turbo Frame.
  #
  # ## Use when
  # - One part of a page is slow, and the rest is useful without it.
  #
  # ## Don't use when
  # - It is what people came for. Render it with the page.
  # - You are waiting for a task to finish. Use `progress` or `spinner`.
  #
  # ## Accessibility contract
  # - **Guarantees:** the frame is marked busy while it loads.
  # - **You supply:** a heading outside it, and a placeholder about as big as what
  #   arrives.
  #
  # ## Related
  # `skeleton` · `spinner` · `progress`
  # @logical_path Feedback & Status
  class DeferredComponentPreview < ViewComponent::Preview
    include UIHelper

    # The heading is there at once. The number arrives after it.
    def default
    end
  end
end
