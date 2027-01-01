# frozen_string_literal: true

require "active_support/core_ext/string/inflections"
require_relative "../generators/modelrails_ui/components"

module ModelrailsUi
  module ComponentHelper
    # Lexxy sends lexxy:change instead of the browser's own events.
    FORM_DRAFT_ACTIONS = %w[
      input->form-draft#save change->form-draft#save lexxy:change->form-draft#save turbo:submit-end->form-draft#submitEnd
    ].join(" ").freeze

    #   <%= ui :button, variant: :outline, tone: :neutral do %>Click<% end %>
    def ui(name, *, **, &)
      klass = "UI::#{name.to_s.camelize}Component".safe_constantize

      unless klass
        raise ModelrailsUi::ComponentNotFoundError,
          "Component `UI::#{name.to_s.camelize}Component` not found. #{missing_component_hint(name.to_s)}"
      end

      render(klass.new(*, **), &)
    end

    #   <%= form_with model: @article, id: "article_form", data: form_draft do |form| %>
    def form_draft(key: nil, expires_in: nil, controller: nil, action: nil, **data)
      {
        controller: ["form-draft", controller].compact.join(" "),
        action: [FORM_DRAFT_ACTIONS, action].compact.join(" "),
        form_draft_key_value: key,
        form_draft_expires_in_hours_value: expires_in&.in_hours
      }.compact.merge(data)
    end

    private

    def missing_component_hint(name)
      components = ModelrailsUi::Generators::Components
      return components.hint(name) unless components.supported.include?(name)

      "Run `rails g modelrails_ui:add #{name}` to generate it."
    end
  end
end
