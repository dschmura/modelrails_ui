# frozen_string_literal: true

# BROWSER lane. The render lane asserts markup; this one asserts what happens once the
# JavaScript runs — open/close, roving focus, ARIA that a controller keeps in sync, and
# the DOM mutations no amount of static markup can reveal.
#
# It exists because every bug found in the 2026-08 overlay audit was browser-observable
# and this gem structurally could not see any of it: a submenu that outlived its parent
# menu, an avatar that vanished from the accessibility tree after its image 404'd. Both
# rendered perfectly correct markup.
#
# Approach: no test/dummy on disk. A tiny Rack app serves one page per scenario, with a
# real importmap wiring the gem's own controller templates and shared modules against the
# Stimulus runtime — the same module graph a host app gets, so a broken import or an
# unpinned specifier fails here exactly as it would in a fork.
#
# ── WHAT THIS LANE CANNOT PROVE ──────────────────────────────────────────────────────
# The harness serves the components and their JavaScript but NO STYLESHEET: the gem ships
# CSS as Tailwind source, which needs a build step this harness does not run. So:
#
#   * COLOUR CONTRAST — assert_axe_clean disables the color-contrast rule. Against
#     unstyled defaults axe reports on the browser's own colours, so a green result would
#     mean nothing.
#   * TOP-LAYER PROMOTION — top_layer.js promotes only what already computes to
#     `position: fixed`. With no stylesheet nothing does, so it correctly declines and
#     `:popover-open` is never true here. That is the guard working, not a harness bug.
#
# Do NOT inject a style to make either fire — the assertion would prove the injected
# style. Both are proven in modelrails_base against a real app with compiled CSS.
# See docs/testing.md. assert_promoted_to_top_layer below fails loudly to say so.

require "render_test_helper"
require "capybara"
require "capybara/minitest"
require "capybara/cuprite"
require "rack"
# The shared-module registry: the harness resolves `overlays/top_layer` through the same
# SHARED_JS entry the generator uses, so a module the gem forgot to register fails here.
require_relative "../../lib/generators/modelrails_ui/components"

module BrowserHarness
  ADD_TEMPLATES = File.expand_path("../../lib/generators/modelrails_ui/add/templates", __dir__)
  STIMULUS_JS = Dir.glob(
    File.join(Gem::Specification.find_by_name("stimulus-rails").gem_dir, "app/assets/javascripts/stimulus.min.js")
  ).first
  TURBO_JS = File.join(Gem::Specification.find_by_name("turbo-rails").gem_dir, "app/assets/javascripts/turbo.min.js")
  # Trix as Action Text ships it: in a gem of its own since Rails 8.1, inside Action Text before that.
  TRIX_JS = %w[action_text-trix actiontext].filter_map { |name| Gem.loaded_specs[name] || Gem::Specification.find_all_by_name(name).last }
    .map { |spec| File.join(spec.gem_dir, "app/assets/javascripts/trix.js") }.find { |path| File.exist?(path) }
  KEPT_STATE_JS = File.expand_path("kept_state.js", __dir__)
  # axe is injected on demand rather than shipped in the page, so it never influences the
  # DOM under test until an assertion asks for it.
  AXE_JS = Dir.glob(
    File.join(Gem::Specification.find_by_name("axe-core-api").gem_dir, "**/axe.min.js")
  ).first

  # Registered by `scenario`; each block returns the HTML body for one page.
  SCENARIOS = {}

  class << self
    # What the server would render differently next time. A scenario body reads it on every request.
    attr_accessor :server_state

    # controllers: stimulus identifiers to register, resolved to <component>/<name>_controller.js
    # modules:     shared ES modules (Components::SHARED_JS namespaces) the controllers import
    # libraries:   scripts an app loads beside its own, "trix"
    def scenario(name, controllers: [], modules: [], libraries: [], &body)
      SCENARIOS[name.to_s] = {controllers: controllers, modules: modules, libraries: libraries, body: body}
    end

    # A page real Turbo refreshes by morphing. "<name>/guarded" is the same page in an app
    # that also keeps the attributes the browser changed (kept_state.js).
    def refreshing_scenario(name, controllers:, modules: [], libraries: [], &body)
      {name => %w[turbo], "#{name}/guarded" => %w[turbo kept_state]}.each do |path, turbo|
        SCENARIOS[path] = {controllers: controllers, modules: modules, body: body, libraries: turbo + libraries}
      end
    end

    def controller_source(identifier)
      file = "#{identifier.tr("-", "_")}_controller.js"
      path = Dir.glob(File.join(ADD_TEMPLATES, "*", file)).first
      raise "no template ships #{file}" unless path

      File.read(path)
    end

    def module_source(namespace, name)
      entry = Array(ModelrailsUi::Generators::Components::SHARED_JS.values.flatten)
        .find { |m| m[:dir] == namespace && File.basename(m[:source], ".js") == name }
      raise "no shared module #{namespace}/#{name}" unless entry

      File.read(File.join(ADD_TEMPLATES, entry[:source]))
    end
  end

  # Serves the page plus every JS file it imports. Deliberately mirrors a host's importmap
  # rather than inlining the sources: a controller importing an unpinned bare specifier
  # must fail here the way it would in a real app.
  APP = lambda do |env|
    path = env["PATH_INFO"]

    if (m = path.match(%r{\A/js/controllers/(.+)\.js\z}))
      return [200, {"content-type" => "text/javascript"}, [controller_source_for(m[1])]]
    end
    if (m = path.match(%r{\A/js/modules/([^/]+)/(.+)\.js\z}))
      return [200, {"content-type" => "text/javascript"}, [BrowserHarness.module_source(m[1], m[2])]]
    end
    libraries = {"/js/stimulus.js" => STIMULUS_JS, "/js/turbo.js" => TURBO_JS, "/js/kept_state.js" => KEPT_STATE_JS, "/js/trix.js" => TRIX_JS}
    return [200, {"content-type" => "text/javascript"}, [File.read(libraries[path])]] if libraries.key?(path)
    if path == "/stream"
      stream = '<turbo-stream action="append" targets="main"><template><p>One more</p></template></turbo-stream>'
      return [200, {"content-type" => "text/vnd.turbo-stream.html"}, [stream]]
    end
    # A save the server refuses: the form comes back as it was sent, which the test puts in server_state.
    if path.start_with?("/save/") && BrowserHarness.server_state&.dig(:refuse)
      return [422, {"content-type" => "text/html"}, [BrowserHarness.page(SCENARIOS[path.delete_prefix("/save/")])]]
    end
    # A form's own save: redirect back to the page it was sent from.
    return [303, {"location" => path.delete_prefix("/save")}, []] if path.start_with?("/save/")

    scenario = SCENARIOS[path.delete_prefix("/")]
    return [404, {"content-type" => "text/plain"}, ["no scenario at #{path}"]] unless scenario

    # Where a form lands when the app stopped it first, which the test puts in server_state.
    stopped = (BrowserHarness.server_state in {stopped: true}) ? {"x-form-refused" => "1"} : {}
    [200, {"content-type" => "text/html", **stopped}, [BrowserHarness.page(scenario)]]
  end

  def self.controller_source_for(identifier) = controller_source(identifier)

  def self.axe_source = File.read(AXE_JS)

  def self.page(scenario)
    imports = {"@hotwired/stimulus" => "/js/stimulus.js"}
    scenario[:controllers].each { |c| imports["controllers/#{c}"] = "/js/controllers/#{c}.js" }
    scenario[:modules].each { |m| imports[m] = "/js/modules/#{m}.js" }

    registrations = scenario[:controllers].map do |c|
      "import C_#{c.tr("-", "_")} from \"controllers/#{c}\"\n" \
      "application.register(\"#{c}\", C_#{c.tr("-", "_")})"
    end.join("\n")

    libraries = scenario.fetch(:libraries, [])
    turbo_tags = '<meta name="turbo-refresh-method" content="morph">' if libraries.include?("turbo")
    library_tags = libraries.map { |name| %(<script type="module" src="/js/#{name}.js"></script>) }.join

    <<~HTML
      <!doctype html>
      <html lang="en"><head><meta charset="utf-8"><title>harness</title>
      <script type="importmap">#{{imports: imports}.to_json}</script>
      #{turbo_tags}#{library_tags}
      </head>
      <body>
        <!-- A landmark wrapper so axe's `region` rule reports on the COMPONENT rather than
             on the harness page having no landmarks of its own. -->
        <main tabindex="-1">
        #{scenario[:body].call}
        </main>
        <!-- As in an app, a Turbo visit keeps the Stimulus that is already running. -->
        <script type="module" data-turbo-eval="false">
          import { Application } from "@hotwired/stimulus"
          const application = Application.start()
          // Stimulus catches errors thrown in lifecycle callbacks and routes them here
          // rather than letting them reach window.onerror — so `js_errors` never sees a
          // controller that throws in connect(). Recording them is the only way this lane
          // can tell a working component from a silently dead one.
          window.__stimulusErrors = []
          application.handleError = (error, message, detail) => {
            window.__stimulusErrors.push(`${message}: ${error && error.message}`)
          }
          #{registrations}
          window.__stimulusReady = true
        </script>
      </body></html>
    HTML
  end
end

Capybara.register_driver(:cuprite_gem) do |app|
  Capybara::Cuprite::Driver.new(app, headless: true, js_errors: true, process_timeout: 30, timeout: 15,
    window_size: [1200, 900],
    **(Process.uid.zero? ? {browser_options: {"no-sandbox" => nil, "disable-dev-shm-usage" => nil}} : {}))
end

# webrick, not puma: the harness serves a handful of small static responses, so the
# lighter server keeps the lane's startup cost down and avoids another dependency.
Capybara.server = :webrick
Capybara.app = BrowserHarness::APP
Capybara.default_driver = :cuprite_gem
Capybara.default_max_wait_time = 5

BrowserHarness.refreshing_scenario("elsewhere", controllers: []) { "Another page" }

# js_errors: true above turns an exception inside a controller into a test failure rather
# than a silently dead component — the failure mode this lane exists to catch.
class BrowserTestCase < Minitest::Test
  include Capybara::DSL
  include Capybara::Minitest::Assertions

  def teardown
    Capybara.reset_sessions!
    BrowserHarness.server_state = nil
    super
  end

  def visit_scenario(name)
    visit("/#{name}")
    # Stimulus boots asynchronously; without this an action can be dispatched before the
    # controller connects and the assertion fails for the wrong reason.
    Timeout.timeout(5) { sleep 0.02 until page.evaluate_script("window.__stimulusReady === true") }
  end

  # A page in a fresh headless browser may not have focus, and then nothing on it hears focus come or go.
  def focus_the_page = page.driver.browser.page.command("Emulation.setFocusEmulationEnabled", enabled: true)

  # Turbo's own refresh stream, as a broadcast delivers it: fetch this page again, morph it in.
  def refresh_page(server_state = BrowserHarness.server_state)
    BrowserHarness.server_state = server_state
    expect_a_morph
    page.execute_script(<<~JS)
      document.body.insertAdjacentHTML("beforeend", '<turbo-stream action="refresh"></turbo-stream>')
    JS
    wait_for_the_morph
  end

  def expect_a_morph
    page.execute_script(<<~JS)
      window.__morphed = false
      document.addEventListener("turbo:render", (event) => {
        window.__morphed = event.detail.renderMethod === "morph"
      }, { once: true })
    JS
  end

  # Two frames on, Stimulus has handled the mutations the morph caused.
  def wait_for_the_morph
    Timeout.timeout(5) { sleep 0.02 until page.evaluate_script("window.__morphed === true") }
    page.evaluate_async_script("requestAnimationFrame(() => requestAnimationFrame(arguments[0]))")
  end

  # Leaves with Turbo and returns with the Back button, to Turbo's copy of the page as it was left.
  def leave_and_come_back
    page.execute_script("Turbo.visit('/elsewhere')")

    assert_text "Another page"
    # Clear of everything, or the page coming back under the pointer opens a panel itself.
    page.driver.browser.mouse.move(x: 1100, y: 850)
    page.go_back

    assert_no_text "Another page"
    page.evaluate_async_script("requestAnimationFrame(() => requestAnimationFrame(arguments[0]))")
  end

  def press(key) = page.driver.browser.keyboard.type(key)

  # A tripwire, not a helper. Promotion is unprovable here (no compiled CSS — see the
  # header), and the mistake is easy to make because the assertion LOOKS reasonable. Rather
  # than let someone write it and watch it fail for an opaque reason, fail with the reason.
  def assert_promoted_to_top_layer(*)
    flunk <<~MSG
      Top-layer promotion cannot be proven in the browser lane.

      This harness serves no compiled stylesheet, so nothing computes to `position: fixed`
      and top_layer.js correctly declines to promote. `:popover-open` is never true here.

      Do not inject a style to force it — the test would prove the injected style rather
      than the component. Assert promotion in modelrails_base instead:
      spec/system/ui/overlay_stacking_context_spec.rb

      See docs/testing.md.
    MSG
  end

  # A controller that throws in a lifecycle callback renders nothing visibly wrong — it
  # just stops working. Assert explicitly that none did.
  def assert_no_stimulus_errors
    errors = page.evaluate_script("window.__stimulusErrors || []")

    assert_empty errors, "Stimulus reported controller errors:\n  #{errors.join("\n  ")}"
  end

  # Structural accessibility only. `color-contrast` is OFF because the stylesheet ships as
  # Tailwind source and this harness serves no compiled CSS — axe would report against
  # unstyled defaults and a green result would mean nothing. AAA contrast is proven in
  # modelrails_base against real compiled CSS; do not re-enable it here without also
  # building the stylesheet.
  def assert_axe_clean(within: "body")
    page.execute_script(BrowserHarness.axe_source) unless page.evaluate_script("typeof axe !== 'undefined'")
    violations = page.evaluate_async_script(<<~JS, within)
      const [selector, done] = [arguments[0], arguments[1]];
      axe.run(document.querySelector(selector), { rules: { "color-contrast": { enabled: false } } })
         .then((r) => done(r.violations.map((v) => v.id + ": " + v.nodes.length + " node(s) — " + v.help)))
         .catch((e) => done(["axe failed to run: " + e.message]));
    JS

    assert_empty violations, "axe violations in #{within}:\n  #{violations.join("\n  ")}"
  end

  # What the browser's own accessibility tree calls each element with this role, in page order.
  def accessible_names(role)
    page.driver.browser.page.command("Accessibility.getFullAXTree").fetch("nodes")
      .reject { |node| node["ignored"] }
      .select { |node| node.dig("role", "value") == role }
      .map { |node| node.dig("name", "value") }
  end

  # assert_axe_clean reads violations only. These rules must not end in "needs review" either.
  def assert_axe_settled(*rules)
    page.execute_script(BrowserHarness.axe_source) unless page.evaluate_script("typeof axe !== 'undefined'")
    unsettled = page.evaluate_async_script(<<~JS, rules)
      const [rules, done] = [arguments[0], arguments[1]];
      axe.run(document.body, { runOnly: { type: "rule", values: rules } })
         .then((r) => done(["violations", "incomplete"].flatMap((kind) =>
           r[kind].map((v) => `${v.id} (${kind}): ${v.nodes.map((n) => n.html).join(", ")}`))))
         .catch((e) => done(["axe failed to run: " + e.message]));
    JS

    assert_empty unsettled, "axe did not settle:\n  #{unsettled.join("\n  ")}"
  end
end
