# frozen_string_literal: true

# Ergonomic facade for the vendored UI::* ViewComponents. Renders a component by
# short name, hiding the `render UI::…Component.new` boilerplate so the component
# class stays an implementation detail:
#
#   ui :button, "Save", variant: :solid, tone: :primary
#   ui(:dialog, title: "Edit profile") { "body" }
#
# Positional and keyword args forward straight to the component's initializer.
# An unknown name raises NameError — a boundary guard, in the same spirit as the
# components' own input validation.
module UIHelper
  def ui(name, *args, **kwargs, &block)
    render(ui_component_class(name).new(*args, **kwargs), &block)
  end

  private

  # Asks before loading, so a NameError from inside a component surfaces unchanged.
  def ui_component_class(name)
    class_name = "#{name.to_s.camelize}Component"
    return UI.const_get(class_name) if defined?(UI) && UI.const_defined?(class_name)

    raise NameError.new("No component UI::#{class_name}. " \
      "Run `bin/rails g modelrails_ui:list` to see what there is, or add your own: " \
      "https://github.com/dschmura/modelrails_ui/blob/main/CONTRIBUTING.md", class_name.to_sym)
  end
end
