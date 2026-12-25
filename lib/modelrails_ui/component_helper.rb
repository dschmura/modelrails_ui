# frozen_string_literal: true

require "active_support/core_ext/string/inflections"
require_relative "../generators/modelrails_ui/components"

module ModelrailsUi
  module ComponentHelper
    #   <%= ui :button, variant: :outline, tone: :neutral do %>Click<% end %>
    def ui(name, *, **, &)
      klass = "UI::#{name.to_s.camelize}Component".safe_constantize

      unless klass
        raise ModelrailsUi::ComponentNotFoundError,
          "Component `UI::#{name.to_s.camelize}Component` not found. #{missing_component_hint(name.to_s)}"
      end

      render(klass.new(*, **), &)
    end

    private

    def missing_component_hint(name)
      components = ModelrailsUi::Generators::Components
      return components.hint(name) unless components.supported.include?(name)

      "Run `rails g modelrails_ui:add #{name}` to generate it."
    end
  end
end
