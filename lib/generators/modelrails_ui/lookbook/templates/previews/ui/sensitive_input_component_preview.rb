# frozen_string_literal: true

module UI
  # # Sensitive input
  #
  # A field for a password, a token or an API key, with a button that shows what is in it.
  #
  # ## Use when
  # - The person types or pastes a secret and needs to check it.
  #
  # ## Don't use when
  # - The value isn't secret. Use `input`.
  # - The person only copies the value and may see it. Use `copy`.
  #
  # ## Accessibility contract
  # - **Guarantees:** a real label or an `aria-label`; a button named by what it
  #   will do, "Show API key" or "Hide API key"; no spelling check, because some
  #   browsers send the text they check to a server.
  # - **You supply:** `label:` as a noun, and the right `autocomplete:` for a password.
  #
  # ## Related
  # `input` · `copy` · `input_otp` · `form_field`
  # @logical_path Forms & Inputs
  class SensitiveInputComponentPreview < ViewComponent::Preview
    include UIHelper

    # A password being chosen, so a password manager offers a new one.
    def default
    end
  end
end
