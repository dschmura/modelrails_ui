# frozen_string_literal: true

require "render_test_helper"
load_component "button", "button_component.rb.tt"
load_component "input", "input_component.rb.tt"
load_component "label", "label_component.rb.tt"
load_component "sensitive_input", "sensitive_input_component.rb.tt"

class SensitiveInputRenderTest < ViewComponent::TestCase
  def render_field(**opts)
    render_inline(UI::SensitiveInputComponent.new(name: "service[api_key]", label: "API key", **opts))
  end

  def test_it_is_a_password_input_with_a_real_label
    render_field(value: "s3cret")

    assert_selector "input[type=password][name='service[api_key]'][value=s3cret]#service_api_key"
    assert_selector "label[for=service_api_key]", text: "API key"
  end

  # A browser may send text it checks for spelling to a server.
  def test_the_browser_keeps_its_help_to_itself
    render_field

    assert_selector "input[autocomplete=off][spellcheck=false][autocapitalize=none][autocorrect=off]"
  end

  def test_autocomplete_lets_a_password_manager_help
    render_field(autocomplete: "new-password")

    assert_selector "input[autocomplete=new-password]"
  end

  def test_a_name_in_any_alphabet_gives_an_id
    render_inline(UI::SensitiveInputComponent.new(name: "町[鍵]", label: "鍵"))

    assert_selector "label[for='町_鍵']"
    assert_selector "input[id='町_鍵']"
  end

  def test_a_hidden_label_still_names_the_input
    render_field(label_hidden: true)

    assert_no_selector "label"
    assert_selector "input[aria-label='API key']"
  end

  def test_required_marks_the_label_and_the_input
    render_field(required: true)

    assert_selector "input[required][aria-required=true]"
    assert_selector "label span[aria-hidden=true]", text: "*"
  end

  def test_the_error_state_and_the_hint_reach_the_input
    render_field(invalid: true, describedby: "key-hint")

    assert_selector "input[aria-invalid=true][aria-describedby=key-hint].border-danger"
  end

  def test_other_attributes_reach_the_input
    render_field(id: "key", class: "font-mono", minlength: 12, data: {controller: "strength"})

    assert_selector "input#key.font-mono[minlength='12'][data-controller=strength]"
    assert_selector "label[for=key]"
  end

  def test_a_caller_cannot_unmask_it
    render_field(type: "text")
    render_inline(UI::SensitiveInputComponent.new(:name => "key", :label => "Key", "type" => "text"))

    assert_no_selector "input[type=text]"
    assert_selector "input[type=password]"
  end

  def test_a_blank_name_or_label_raises_and_says_what_to_pass
    {name: "service[api_key]", label: "API key"}.to_a.product([nil, "", " "]).each do |(option, example), blank|
      error = assert_raises(ArgumentError) { render_field(option => blank) }

      assert_includes error.message, "#{option}: can't be blank"
      assert_includes error.message, example
    end
  end
end
