# frozen_string_literal: true

# Runs the block as an app without the gem would: requiring it fails, and its constant is gone.
module OptionalGem
  def without_gem(name, constant, component)
    hidden = Object.send(:remove_const, constant) if Object.const_defined?(constant)
    component.define_singleton_method(:require) { |path| (path == name) ? raise(LoadError, "no #{name} here") : super(path) }
    yield
  ensure
    component.singleton_class.remove_method(:require)
    Object.const_set(constant, hidden) if hidden
  end
end
