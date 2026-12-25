# frozen_string_literal: true

require_relative "lib/modelrails_ui/version"

Gem::Specification.new do |spec|
  spec.name = "modelrails_ui"
  spec.version = ModelrailsUi::VERSION
  spec.authors = ["Alexey Poimtsev", "Dave Chmura"]
  spec.email = ["alexey.poimtsev@gmail.com", "hello@modelrails.io"]

  spec.summary = "Primitive view components and helpers for Rails applications"
  spec.description = "Provides a set of primitive view components and helpers for building " \
                     "UI in Rails applications with minimal overhead."
  spec.homepage = "https://github.com/dschmura/modelrails_ui"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.3.0"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "https://github.com/dschmura/modelrails_ui"
  spec.metadata["changelog_uri"] = "https://github.com/dschmura/modelrails_ui/blob/main/CHANGELOG.md"
  spec.metadata["rubygems_mfa_required"] = "true"

  spec.files = Dir.chdir(__dir__) do
    Dir["{lib}/**/*", "docs/**/*.md", "LICENSE.txt", "README.md", "CHANGELOG.md",
      "bin/migrate-component-header", "bin/prose-stats", "bin/header-fidelity"].reject { |f| File.directory?(f) }
  end
  spec.require_paths = ["lib"]

  spec.add_dependency "railties", ">= 8.0"
  spec.add_dependency "view_component", ">= 4.14"

  spec.add_development_dependency "rails", ">= 8.0"
  spec.add_development_dependency "simplecov", "~> 0.21"
  spec.add_development_dependency "appraisal"
  spec.add_development_dependency "capybara" # render-test assertions + the browser lane
  # Browser lane (test/system): a real Chrome via CDP, plus the Stimulus runtime the
  # controllers import. Behaviour that only exists once JS runs cannot be proven any
  # other way — the render lane asserts markup and is blind to it.
  spec.add_development_dependency "cuprite"
  # The browser lane sets `Capybara.server = :webrick` (system_test_helper.rb).
  # It arrived transitively via ferrum until ferrum dropped the dependency, at
  # which point a fresh resolve produced a bundle the system lane could not boot.
  # Something you require is something you declare.
  spec.add_development_dependency "webrick"
  # The component templates are linted as what they become — Rails app code —
  # rather than as gem code. See .rubocop-templates.yml.
  spec.add_development_dependency "rubocop-rails-omakase"
  spec.add_development_dependency "stimulus-rails"
  spec.add_development_dependency "axe-core-capybara"
  spec.add_development_dependency "lefthook"
  spec.add_development_dependency "tailwind_merge" # render harness backs cn with real tailwind_merge (host gets it via install generator)
end
