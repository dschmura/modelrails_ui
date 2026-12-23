# frozen_string_literal: true

require_relative "../components"
require_relative "../detector"

module ModelrailsUi
  module Generators
    class AddGenerator < Rails::Generators::Base
      include Detector

      source_root File.expand_path("templates", __dir__)

      desc "Copy components the gem ships into your app. " \
        "To start one of your own, use modelrails_ui:new_component."

      argument :components, type: :array

      def copy_components
        @copied = []
        @unknown = []

        expanded = Components.expand(components)
        added = expanded - components
        say "  Also installing dependencies: #{added.join(", ")}", :cyan if added.any?

        expanded.each { |name| copy_or_skip(name, added) }
      end

      def report_summary
        say "" if @copied&.any? || @unknown&.any?
        say "  Copied: #{@copied.join(", ")}", :green if @copied&.any?
        return if @unknown.blank?

        say "  Failed: #{@unknown.join(", ")} (unknown)", :red
        say "  Run `rails g modelrails_ui:list` to see all available components.", :cyan
        abort
      end

      def report_setup_notes
        @copied&.each do |name|
          note = Components::SETUP_NOTES[name]
          next unless note

          say ""
          say "  ── Setup required for #{name} ──────────────────────────", :yellow
          note.each_line { |line| say "  #{line.chomp}", :cyan }
          say ""
        end
      end

      # Wrapped in no_commands so Thor::Group does not treat these helper
      # overrides as public generator tasks (which it would auto-invoke with
      # no arguments, raising ArgumentError).
      no_commands do
        def template(source, *args, **options, &block)
          destination = args.first || options[:to]
          warn_overwrite(destination) if destination
          super
        end

        def copy_file(source, *args, **options)
          destination = args.first || options[:to]
          warn_overwrite(destination) if destination
          super
        end
      end

      private

      # A dependency (not explicitly requested) that is already on disk is left
      # alone rather than copied over — a customised app/components/ui/button_component.rb
      # should not hit the overwrite prompt just because some other component needs
      # button. An explicitly requested name always copies, matching today's behaviour.
      def copy_or_skip(name, added)
        unless Components.supported.include?(name)
          @unknown << name
          say "  Unknown component: #{name}.", :red
          Components.hint(name).each_line { |line| say "  #{line.chomp}", :cyan }
          return
        end

        if added.include?(name) && Components.installed?(name, destination_root)
          say "  #{name} already installed — left alone (dependency of #{dependency_parent(name)})", :cyan
          return
        end

        copy_component(name)
        @copied << name
      end

      # Which explicitly requested component pulled `name` in, for the
      # already-installed message. Walks DEPENDENCIES transitively so a
      # dependency-of-a-dependency still attributes back to something the
      # caller actually typed.
      def dependency_parent(name)
        components.find { |requested| depends_on?(requested, name) }
      end

      def depends_on?(component, target, seen = [])
        return false if seen.include?(component)

        seen << component
        deps = Components::DEPENDENCIES.fetch(component, [])
        deps.include?(target) || deps.any? { |dep| depends_on?(dep, target, seen) }
      end

      def copy_component(name)
        # source_root is a class-level macro; reference it via the class.
        dir = File.join(self.class.source_root, name)
        Dir.each_child(dir).sort.each { |file| copy_template_file(name, file) }
        copy_extra_stimulus(name)
        copy_shared_js(name)
        copy_shared_rb(name)
      end

      def copy_template_file(component, file)
        source = "#{component}/#{file}"

        case file
        when /\.rb\.tt\z/
          # Shared modules are copied once via copy_shared_rb, not per-declarer.
          template source, rb_tt_destination(component, file) unless shared_rb_source?(component, file)
        when /\.html\.erb\z/
          copy_file source, html_erb_destination(file)
        when /_controller\.js\z/
          copy_js_controller source, file.delete_suffix("_controller.js")
        when /\.js\z/
          # Shared ES module — placed via Components::SHARED_JS, not from here, because
          # several components share one copy. Nothing to do on this pass.
        else
          # Never drop a template file silently: a new kind of asset that nobody taught
          # the generator about is a bug, and used to vanish without a word.
          say "  Skipped #{source} — unrecognised template file type.", :yellow
        end
      end

      # A leading-underscore .html.erb is a Rails view partial (e.g. _modal) →
      # app/views/shared/. Everything else is a component sidecar template →
      # app/components/ui/.
      def html_erb_destination(file)
        file.start_with?("_") ? "app/views/shared/#{file}" : "app/components/ui/#{file}"
      end

      # Non-component Ruby templates (a form builder is not a ViewComponent) are
      # routed by Components::NON_COMPONENT_RB; everything else keeps the
      # app/components/ui/ default.
      def rb_tt_destination(component, file)
        Components::NON_COMPONENT_RB.fetch("#{component}/#{file}") do
          "app/components/ui/#{file.delete_suffix(".tt")}"
        end
      end

      def copy_extra_stimulus(name)
        config = Components::EXTRA_STIMULUS[name]
        copy_js_controller(config[:source], config[:name]) if config
      end

      def copy_shared_rb(name)
        Array(Components::SHARED_RB[name]).each do |mod|
          template mod.fetch(:source), mod.fetch(:dest)
        end
      end

      def shared_rb_source?(component, file)
        Components::SHARED_RB.values.flatten.any? { |m| m.fetch(:source) == "#{component}/#{file}" }
      end

      def copy_shared_js(name)
        Array(Components::SHARED_JS[name]).each do |mod|
          copy_file mod.fetch(:source), shared_js_destination(mod)
          pin_shared_js(mod.fetch(:dir))
        end
      end

      def shared_js_destination(mod)
        "app/javascript/#{mod.fetch(:dir)}/#{File.basename(mod.fetch(:source))}"
      end

      def shared_js_pin(dir)
        %(pin_all_from "app/javascript/#{dir}", under: "#{dir}")
      end

      # The module is imported by bare specifier, so without the pin the controller throws
      # on import and silently never connects. Add it rather than print an instruction —
      # a missed manual step here is invisible until something stops working.
      def pin_shared_js(dir)
        importmap = "config/importmap.rb"
        pin = shared_js_pin(dir)

        unless File.exist?(File.join(destination_root, importmap))
          say "  No #{importmap} — add this to your JS entry point yourself:", :yellow
          say "    #{pin}", :cyan
          return
        end

        if File.read(File.join(destination_root, importmap)).include?(pin)
          say "  importmap already pins #{dir}", :green
          return
        end

        append_to_file importmap, "\n#{pin}\n"
        say "  importmap → #{pin}", :green
      end

      def copy_js_controller(source, stimulus_name)
        dir = js_controllers_dir
        unless dir
          say "  Could not detect a JS controllers directory.", :yellow
          say "  Copy #{source} manually and register Stimulus `#{stimulus_name}`.", :cyan
          return
        end

        dest = "#{dir}/#{stimulus_name}_controller.js"
        copy_file source, dest
        say "  Stimulus `#{stimulus_name}` → #{dest}", :green
      end

      def warn_overwrite(destination)
        return unless File.exist?(File.join(destination_root, destination))

        say "  #{destination} already exists — identical files are left alone; a differing file prompts (pass --force to overwrite, --skip to keep yours).", :yellow
      end
    end
  end
end
