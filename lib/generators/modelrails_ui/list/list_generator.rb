# frozen_string_literal: true

require_relative "../components"

module ModelrailsUi
  module Generators
    class ListGenerator < Rails::Generators::Base
      desc "List available ModelrailsUi components and whether they are installed"

      def list_components
        say "\nModelrailsUi components:\n\n", :bold
        say "COMPONENT          STATUS"
        say "-" * 32

        Components.supported.each do |component|
          status = Components.installed?(component, destination_root) ? "installed" : "—"
          color = (status == "installed") ? :green : :cyan
          say format("%-18s %s", component, status), color
        end

        say "\nAlso known as:\n\n", :bold
        Components::ALIASES.each { |other, ours| say format("%-18s -> %s", other, ours) }

        say "\nInstall: rails g modelrails_ui:add <name>\n", :cyan
        say "Make your own: rails g modelrails_ui:new_component <name>\n", :cyan
        say "Audit adoption: rake modelrails_ui:adoption\n", :cyan
        say "Missing one? Request it: #{Components::REQUEST_URL}", :cyan
        say "Or build it: #{Components::GUIDE_URL}\n", :cyan
      end
    end
  end
end
