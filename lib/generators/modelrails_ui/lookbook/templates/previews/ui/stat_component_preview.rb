# frozen_string_literal: true

module UI
  # # Stat
  #
  # One headline number with its label, and optionally how it changed.
  #
  # ## Use when
  # - A dashboard or summary page leads with a few key numbers.
  #
  # ## Don't use when
  # - You have several ordinary facts about one record. Use `metadata_list`.
  # - The number is part of a known total. Use `meter`.
  #
  # ## Accessibility contract
  # - **Guarantees:** the direction is a visible word, not only an arrow or a color; no
  #   heading element.
  # - **You supply:** a label that makes sense on its own, and words for good or bad
  #   news when that matters.
  #
  # ## Related
  # `metadata_list` · `meter` · `sparkline`
  # @logical_path Data Display
  class StatComponentPreview < ViewComponent::Preview
    include UIHelper

    # @!group Examples

    # A number and its label.
    def default
    end

    # A change, in words, with an arrow and a color.
    def with_change
    end

    # Up can be bad. Direction and sentiment are separate.
    def rising_costs
    end

    # Little or no change.
    def flat
    end

    # @!endgroup

    # @!group Reference

    # ## Don't — bad news in color only
    #
    # Red is the only sign that this is bad news. Say it in the `hint:` too.
    # @label Don't · bad news in color only
    def dont_color_only
    end

    # @!endgroup
  end
end
