# frozen_string_literal: true

require "render_test_helper"
load_component "label", "label_component.rb.tt"
load_component "form_field", "form_field_component.rb.tt"
load_component "button", "button_component.rb.tt"
load_component "input", "input_component.rb.tt"
load_component "select", "select_component.rb.tt"
load_component "textarea", "textarea_component.rb.tt"
load_component "number_input", "number_input_component.rb.tt"
load_component "input_group", "input_group_component.rb.tt"

class InputGroupRenderTest < ViewComponent::TestCase
  GROUP = "div[data-slot='control']"
  CONTROL = "[data-slot='input-group-control']"

  def view = @view ||= vc_test_controller.view_context

  def input(**opts) = view.render(UI::InputComponent.new(name: "price", **opts))

  def group_classes = page.find(GROUP)[:class].split

  def control_classes = page.find(CONTROL)[:class].split

  def render_price(attrs = {id: "price"}, **opts)
    render_inline(UI::InputGroupComponent.new(**opts)) do |g|
      g.with_leading { "$" }
      g.with_trailing { "USD" }
      input(**g.input_attrs(**attrs))
    end
  end

  def render_slot(html)
    render_inline(UI::InputGroupComponent.new) do |g|
      g.with_leading { html.html_safe }
      input(**g.input_attrs(id: "price"))
    end
  end

  # --- structure ------------------------------------------------------------

  def test_the_parts_sit_in_reading_order_inside_one_control
    render_price

    assert_equal ["$", "", "USD"], page.all("#{GROUP} > *").map(&:text)
    assert_selector "#{GROUP} > #{CONTROL} > input[name='price']"
    assert_no_selector "#{GROUP}[role]"
  end

  def test_unused_slots_render_nothing
    render_inline(UI::InputGroupComponent.new) { input }

    assert_no_selector "[data-slot='input-group-addon']"
  end

  def test_the_group_draws_the_border
    render_price

    %w[rounded-md border border-border-strong bg-surface-raised].each { |name| assert_includes group_classes, name }
  end

  def test_the_control_draws_no_border_background_or_outline_of_its_own
    render_price

    %w[border-0! bg-transparent! shadow-none! outline-none!].each do |name|
      assert_includes control_classes, "[&>*]:#{name}"
    end
  end

  def test_the_outline_is_on_the_group_when_the_control_has_focus
    render_price

    %w[outline-2 outline-offset-2 outline-interactive-focus].each do |name|
      assert_includes group_classes, "has-[[data-slot=input-group-control]_:focus-visible]:#{name}"
    end
    assert_empty group_classes.grep(/ring|overflow-hidden/)
  end

  # --- linking the added text to the control ---------------------------------

  def test_input_attrs_link_the_text_to_the_control
    render_price

    assert_selector "input#price[aria-describedby='price-leading price-trailing']"
    assert_selector "span#price-leading", text: "$"
    assert_selector "span#price-trailing", text: "USD"
  end

  def test_the_fields_own_error_and_hint_are_read_first
    field = UI::FormFieldComponent.new(label: "Price", id: "price", hint: "Before tax", error: "is too low")
    render_price(field.input_attrs)

    assert_selector "input#price[aria-describedby='price-error price-hint price-leading price-trailing']"
  end

  def test_a_button_is_not_read_as_a_description
    render_inline(UI::InputGroupComponent.new) do |g|
      g.with_trailing { view.render(UI::ButtonComponent.new("Apply", variant: :text)) }
      input(**g.input_attrs(id: "code"))
    end

    assert_selector "[data-slot='input-group-addon']:not([id]) button", text: "Apply"
    assert_no_selector "input[aria-describedby]"
  end

  def test_text_has_side_space_and_a_button_does_not
    render_inline(UI::InputGroupComponent.new) do |g|
      g.with_leading { "$" }
      g.with_trailing { view.render(UI::ButtonComponent.new("Apply", variant: :text)) }
      input
    end

    assert_selector "[data-slot='input-group-addon'].ps-3", text: "$"
    assert_no_selector "[data-slot='input-group-addon'].pe-3"
  end

  def test_input_attrs_need_an_id_and_say_where_to_put_it
    field = UI::FormFieldComponent.new
    error = assert_raises(ArgumentError) { render_price(field.input_attrs) }

    assert_includes error.message, "form_field"
    assert_includes error.message, "id:"
  end

  def test_a_slot_with_nothing_to_say_is_not_linked
    ['<svg aria-hidden="true"><title>Globe</title></svg>', "<svg></svg>", '<i aria-hidden="true">*</i>'].each do |icon|
      render_slot(icon)

      assert_no_selector "input[aria-describedby]"
      assert_selector "[data-slot='input-group-addon'].ps-3:not([id])"
    end
  end

  def test_a_named_icon_is_linked
    ['<svg role="img" aria-label="Weight"></svg>', "<svg><title>Weight</title></svg>", '<img alt="Weight">'].each do |icon|
      render_slot(icon)

      assert_selector "input[aria-describedby='price-leading']"
    end
  end

  def test_text_beside_a_button_in_one_slot_raises_instead_of_losing_its_link
    ["kg <button>Apply</button>", "<span>kg</span><button>Apply</button>"].each do |mixed|
      error = assert_raises(ArgumentError) { render_slot(mixed) }

      assert_includes error.message, "not both"
    end
  end

  def test_a_button_with_its_own_wrapper_or_icon_is_fine
    ["<button>Apply</button>\n", '<svg aria-hidden="true"></svg><button>Apply</button>',
      '<div><button>?</button><span role="tooltip">Help</span></div>'].each do |allowed|
      render_slot(allowed)

      assert_no_selector "input[aria-describedby]"
    end
  end

  def test_a_slot_filled_after_input_attrs_raises_instead_of_losing_its_link
    error = assert_raises(ArgumentError) do
      render_inline(UI::InputGroupComponent.new) do |g|
        control = input(**g.input_attrs(id: "weight"))
        g.with_trailing { "kg" }
        control
      end
    end

    assert_includes error.message, "before"
  end

  # --- error state ------------------------------------------------------------

  def test_invalid_thickens_the_groups_border_and_reaches_the_control
    render_price(invalid: true)

    %w[border-2 border-danger bg-danger-surface text-danger].each { |name| assert_includes group_classes, name }
    refute_includes group_classes, "border-border-strong"
    assert_selector "input[aria-invalid='true']"
  end

  def test_a_field_with_an_error_makes_the_group_invalid_too
    render_price({id: "price", invalid: true})

    assert_includes group_classes, "border-2"
  end

  def test_the_group_shows_the_error_of_a_control_marked_invalid_by_hand
    render_inline(UI::InputGroupComponent.new) { input(invalid: true) }

    assert_includes group_classes, "has-[[aria-invalid=true]]:border-2"
    assert_includes group_classes, "has-[[aria-invalid=true]]:border-danger"
  end

  def test_a_valid_group_has_a_thin_border_and_no_error_attribute
    render_price

    refute_includes group_classes, "border-2"
    assert_no_selector "[aria-invalid]"
  end

  # --- disabled state ---------------------------------------------------------

  def test_disabled_fades_the_group_and_disables_the_control
    render_price(disabled: true)

    %w[cursor-not-allowed border-border-strong/50 bg-surface-raised/50].each { |name| assert_includes group_classes, name }
    refute_includes group_classes, "border-border-strong"
    assert_selector "input[disabled]"
  end

  # axe can't tell this text belongs to a disabled control, and people still need to read it.
  def test_disabled_leaves_the_added_text_at_full_contrast
    render_price(disabled: true)

    refute_match(/opacity/, page.find(GROUP)[:class])
    refute_match(/opacity/, page.find("#price-trailing")[:class])
  end

  # A disabled fieldset disables the control without telling the group.
  def test_the_group_follows_a_control_disabled_from_outside
    render_price

    %w[cursor-not-allowed border-border-strong/50 bg-surface-raised/50].each do |name|
      assert_includes group_classes, "has-[[data-slot=input-group-control]>:disabled]:#{name}"
      refute_includes group_classes, name
    end
    assert_no_selector "input[disabled]"
  end

  def test_disabled_shows_in_forced_colors
    render_price(disabled: true)

    assert_includes group_classes, "forced-colors:border-[GrayText]"
    assert_includes group_classes, "forced-colors:has-[[data-slot=input-group-control]>:disabled]:border-[GrayText]"
  end

  # --- the controls it holds ----------------------------------------------------

  def test_it_holds_each_supported_control
    controls = {
      "select" => UI::SelectComponent, "textarea" => UI::TextareaComponent,
      "input[type='number']" => UI::NumberInputComponent
    }
    controls.each do |selector, klass|
      render_inline(UI::InputGroupComponent.new(disabled: true)) do |g|
        g.with_leading { "$" }
        view.render(klass.new(name: "price", **g.input_attrs(id: "price", invalid: true)))
      end

      assert_selector "#{CONTROL} > #{selector}#price[disabled][aria-invalid='true'][aria-describedby='price-leading']"
    end
  end

  def test_the_caller_can_add_classes_and_attributes_but_not_replace_the_slot
    render_inline(UI::InputGroupComponent.new(class: "max-w-xs", id: "group", data: {slot: "other", test: "1"})) { input }

    assert_selector "div#group.max-w-xs[data-slot='control'][data-test='1']"
  end
end
