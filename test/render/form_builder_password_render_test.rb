# frozen_string_literal: true

require "render_test_helper"
require "active_model"
%w[button label form_field input sensitive_input].each { |name| load_component name, "#{name}_component.rb.tt" }
load_component "form_builder", "form_builder.rb.tt"

class SignupAccount
  include ActiveModel::Model

  attr_accessor :password

  validates :password, length: {minimum: 12}
end

class FormBuilderPasswordRenderTest < ViewComponent::TestCase
  def password_field(account = SignupAccount.new, **options)
    builder = UI::FormBuilder.new(:account, account, vc_test_controller.view_context, {})
    Capybara.string(builder.password_field(:password, options))
  end

  def test_reveal_adds_the_show_button_to_a_labelled_field
    field = password_field(reveal: true)

    assert field.has_css?("label[for=account_password]", text: "Password", count: 1)
    assert field.has_css?("input#account_password[type=password][name='account[password]'][aria-label=Password]")
    assert field.has_css?("[data-sensitive-input-show-label-value='Show Password'] button", visible: :all, count: 1)
  end

  def test_reveal_keeps_the_builders_defaults_and_the_callers_options
    field = password_field(reveal: true, help: "At least 12 characters.", required: true, minlength: 12, class: "font-mono")

    assert field.has_css?("input[autocomplete=new-password][aria-describedby=account_password-hint][aria-required=true]")
    assert field.has_css?("input.font-mono[minlength='12']")
    assert field.has_no_css?("input[required]")
  end

  def test_reveal_takes_the_callers_autocomplete
    assert password_field(reveal: true, autocomplete: "current-password").has_css?("input[autocomplete=current-password]")
  end

  def test_reveal_uses_the_callers_label_and_name
    field = password_field(reveal: true, label: "New password", name: "new_password", id: "new")

    assert field.has_css?("label[for=new]", text: "New password")
    assert field.has_css?("input#new[name=new_password][aria-label='New password']")
    assert field.has_css?("[data-sensitive-input-show-label-value='Show New password']")
  end

  # Neither a saved password nor one that was just typed and refused.
  def test_reveal_never_sends_a_password_back
    account = SignupAccount.new(password: "s3cret")
    account.validate

    html = password_field(account, reveal: true).native.to_html

    refute_includes html, "s3cret"
    assert_includes html, "is too short"
    assert_includes html, 'aria-invalid="true"'
  end

  def test_reveal_refuses_a_value_and_says_what_to_use
    [{value: "s3cret"}, {"value" => "s3cret"}].each do |options|
      error = assert_raises(ArgumentError) { password_field(reveal: true, **options) }

      assert_includes error.message, "sensitive_input"
      refute_includes error.message, "s3cret"
    end
  end

  def test_without_reveal_nothing_changes
    [password_field, password_field(reveal: false)].each do |field|
      assert field.has_css?("input[type=password][autocomplete=new-password]")
      assert field.has_no_css?("button, [data-controller], [reveal]", visible: :all)
    end
  end
end
