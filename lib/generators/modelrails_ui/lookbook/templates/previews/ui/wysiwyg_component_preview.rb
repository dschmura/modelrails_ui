# frozen_string_literal: true

module UI
  # # Wysiwyg
  #
  # A rich-text field that sends HTML with its form. It uses **Trix**, which comes with
  # Action Text, with a toolbar of named buttons.
  #
  # ## Use when
  # - People write text with bold, links or lists in it.
  #
  # ## Don't use when
  # - Plain text is enough: use `textarea`.
  # - People add files: use Rails' own `rich_text_area`, which knows where to upload them.
  #
  # ## Accessibility contract
  # - **Guarantees:** a labelled editor region (`role="textbox"`, i18n `aria-label`,
  #   override via `label:`), a named `role="toolbar"` with i18n-labelled toggle
  #   buttons carrying `aria-pressed` + the AAA `focus-ring`, and semantic tokens.
  # - **You supply:** a form-field `name:`, an optional initial `value:`, and a
  #   valid `adapter:` (an unknown value raises).
  # @logical_path Forms & Inputs
  class WysiwygComponentPreview < ViewComponent::Preview
    include UIHelper

    # The default Trix editor with the accessible formatting toolbar.
    def default
    end

    # Pre-filled with initial HTML content via `value:`.
    def with_value
    end

    # Toolbar suppressed (`toolbar: false`) — a bare, still-labelled editor region.
    def without_toolbar
    end
  end
end
