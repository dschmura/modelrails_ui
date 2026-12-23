# frozen_string_literal: true

require_relative "../components"

module ModelrailsUi
  module Generators
    class NewComponentGenerator < Rails::Generators::Base
      source_root File.expand_path("templates", __dir__)

      desc "Start a UI component of your own: the component, a Lookbook preview and its specs. " \
        "To copy one the gem ships, use modelrails_ui:add."

      argument :name, type: :string, desc: "Your component's name, such as price_tag"

      class_option :anyway, type: :boolean, default: false,
        desc: "Use a name that other libraries give to one of our components"

      def refuse_a_name_that_is_not_free
        reason = unusable_name || shipped_name || (parent_name || taken_name if behavior == :invoke)
        abort reason if reason
      end

      def ask_about_a_spelling
        return if behavior == :revoke || Components::ALIASES.key?(component_name)

        guess = Components.suggest(component_name)
        say "Did you mean #{guess}? The gem has that one: bin/rails g modelrails_ui:add #{guess}", :yellow if guess
      end

      def create_component
        template "component.rb.tt", component_path
      end

      def create_preview
        template "preview.rb.tt", "spec/components/previews/ui/#{component_name}_component_preview.rb"
        template "default.html.erb.tt", "spec/components/previews/ui/#{component_name}_component_preview/default.html.erb"
      end

      def create_specs
        template "component_spec.rb.tt", component_spec_path if rspec?
        template "system_spec.rb.tt", system_spec_path if audit?
      end

      def say_what_is_left
        return if behavior == :revoke || options[:pretend]

        say "\nUI::#{class_name} is a starting point. It is not finished.\n", :yellow
        say specs_message
        say <<~TEXT

          Next, fill in the preview's notes and give every variant and state a scenario.
          Change its @logical_path if it belongs in another section than Data Display.

          If people interact with it, start from a native <button> or <input>.
          Write the keyboard test first. For structure, see `copy`: bin/rails g modelrails_ui:add copy
          It has no keyboard tests to follow.

          An accessibility audit can't prove these, so check them by hand:
            - Keyboard use
            - The accessible name
            - Meaning that doesn't depend on color
            - Reduce Motion
            - Forced colors mode
        TEXT
      end

      private

      def component_name = @component_name ||= name.underscore.delete_suffix("_component")

      def class_name = "#{component_name.camelize}Component"

      def human_name = component_name.humanize

      def component_path = "app/components/ui/#{component_name}_component.rb"

      def component_spec_path = "spec/components/ui/#{component_name}_component_spec.rb"

      def system_spec_path = "spec/system/ui/#{component_name}_component_spec.rb"

      def unusable_name
        return "#{name} has a folder or module in it. Use a plain name, such as price_tag." if name.match?(%r{/|::})
        return if name.match?(/\A[a-z][a-z0-9]*(_[a-z0-9]+)*\z/i)

        "#{name} can't be a Ruby class name. Use letters, numbers and underscores, such as price_tag."
      end

      # Destroy checks this too, so it can't delete a component copied from the gem.
      def shipped_name
        return unless Components.shipped?(component_name)
        if behavior == :revoke
          return "#{component_name} came from the gem, so this won't remove it. Delete its files by hand."
        end

        "The gem already has #{component_name}. " \
          "Run: bin/rails g modelrails_ui:add #{Components.template_dir(component_name)}"
      end

      def parent_name
        return unless component_name == "application"

        "UI::ApplicationComponent would become the parent of every UI component. Pick another name."
      end

      def taken_name
        return "#{component_path} already exists. Edit it, or pick another name." if exists?(component_path)
        return if options[:anyway]

        ours = Components::ALIASES[component_name]
        return unless ours

        "#{component_name} is called #{ours} here. Run: bin/rails g modelrails_ui:add #{ours}\n" \
          "If yours is something else, add --anyway."
      end

      def exists?(path) = File.exist?(File.join(destination_root, path))

      def rspec? = exists?("spec/rails_helper.rb")

      def audit?
        rspec? && Dir.glob(File.join(destination_root, "spec/support/**/*.rb"))
          .any? { |file| File.read(file).match?(/^\s*def expect_aaa_in_both_themes\b/) }
      end

      def specs_message
        return <<~TEXT unless rspec?
          Skipped both specs: this app has no spec/rails_helper.rb.
          Check by hand that it renders, that a caller's class: wins, and that text contrast is at least 7:1 in light and dark.
        TEXT

        run = "Run its specs: bundle exec rspec #{[component_spec_path, (system_spec_path if audit?)].compact.join(" ")}\n" \
          "One example fails on purpose. Its message says what to replace it with.\n"
        return run if audit?

        run + <<~TEXT

          Skipped the system spec: nothing in spec/support defines expect_aaa_in_both_themes.
          Check by hand that text contrast is at least 7:1 in light and dark.
        TEXT
      end
    end
  end
end
