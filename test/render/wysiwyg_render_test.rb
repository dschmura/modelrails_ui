# frozen_string_literal: true

require "render_test_helper"
%w[button input label toolbar wysiwyg].each { |name| load_component name, "#{name}_component.rb.tt" }

class WysiwygRenderTest < ViewComponent::TestCase
  # --- Trix (default adapter) ---

  def test_default_adapter_renders_a_labelled_trix_editor_region
    render_inline(UI::WysiwygComponent.new(name: "body"))

    # The editor region carries an accessible name (i18n default) + textbox role.
    assert_selector "trix-editor[role='textbox'][aria-multiline='true'][aria-label='Rich text editor']", visible: :all
    # And the hidden input wires the form field name.
    assert_selector "input[type='hidden'][name='body']", visible: :all
  end

  def test_custom_label_names_the_editor_region
    render_inline(UI::WysiwygComponent.new(name: "body", label: "Article body"))

    assert_selector "trix-editor[aria-label='Article body']", visible: :all
  end

  def test_editor_carries_the_focus_ring_not_an_outline_none
    render_inline(UI::WysiwygComponent.new(name: "body"))

    assert_selector "trix-editor.focus-ring", visible: :all
  end

  # --- Toolbar buttons: accessible names + pressed state + focus-ring ---

  def test_toolbar_is_a_named_landmark
    render_inline(UI::WysiwygComponent.new(name: "body"))

    assert_selector "div[role='toolbar'][aria-label='Formatting']", visible: :all
  end

  # Every Trix toolbar control is wired to its attribute AND carries an i18n
  # accessible name (data-driven so it stays a single logical assertion).
  EXPECTED_BUTTONS = {
    "bold" => "Bold",
    "italic" => "Italic",
    "strike" => "Strikethrough",
    "href" => "Link",
    "bullet" => "Bulleted list",
    "number" => "Numbered list"
  }.freeze

  def test_toolbar_buttons_have_i18n_accessible_names
    render_inline(UI::WysiwygComponent.new(name: "body"))

    EXPECTED_BUTTONS.each do |attribute, label|
      assert_selector "button[aria-label='#{label}'][data-trix-attribute='#{attribute}']", visible: :all
    end
  end

  def test_toolbar_buttons_advertise_toggle_state_and_carry_the_focus_ring
    render_inline(UI::WysiwygComponent.new(name: "body"))

    # Every toolbar control is a real toggle button with an offset focus-ring.
    assert_selector "button.focus-ring[type='button'][aria-pressed='false']", minimum: 6, visible: :all
  end

  # Someone using voice control says what they see.
  def test_the_words_on_a_button_are_in_its_name
    render_inline(UI::WysiwygComponent.new(name: "body"))
    buttons = page.all("button[data-trix-attribute]", visible: :all)

    assert_equal 6, buttons.size
    buttons.each { |button| assert_includes button["aria-label"], button.text(:all).strip }
  end

  def test_toolbar_buttons_are_44px
    render_inline(UI::WysiwygComponent.new(name: "body"))

    assert_selector "button.min-h-input.min-w-11[data-trix-attribute]", count: 6, visible: :all
  end

  def test_toolbar_can_be_suppressed
    render_inline(UI::WysiwygComponent.new(name: "body", toolbar: false))

    assert_no_selector "div[role='toolbar']", visible: :all
    assert_no_selector "button[data-trix-attribute]", visible: :all
    # The editor still renders and stays labelled.
    assert_selector "trix-editor[aria-label='Rich text editor']", visible: :all
  end

  # --- Lexxy ---

  def test_lexxy_gets_the_field_and_no_uploads
    render_inline(UI::WysiwygComponent.new(name: "post[body]", adapter: :lexxy, value: "<p>Hi</p>", placeholder: "Your story"))

    assert_selector "lexxy-editor#post_body[name='post[body]'][value='<p>Hi</p>'][placeholder='Your story'][attachments='false']", visible: :all
    assert_selector "lexxy-editor[aria-label='Rich text editor']", visible: :all
    assert_no_selector "input, trix-toolbar, [data-controller~='wysiwyg']", visible: :all
  end

  def test_lexxy_takes_a_form_fields_wiring
    render_inline(UI::WysiwygComponent.new(name: "body", adapter: :lexxy, id: "story", describedby: "story-error", invalid: true, required: true))

    assert_selector "lexxy-editor#story[aria-describedby='story-error'][aria-invalid='true'][required]:not([aria-label])", visible: :all
  end

  def test_lexxy_without_a_toolbar
    render_inline(UI::WysiwygComponent.new(name: "body", adapter: :lexxy, toolbar: false))

    assert_selector "lexxy-editor[toolbar='false']", visible: :all
  end

  # --- What went with Quill says so ---

  def test_quill_raises_and_names_the_editor_to_use
    error = assert_raises(ArgumentError) { UI::WysiwygComponent.new(name: "body", adapter: :quill) }

    assert_includes error.message, "Quill support was removed in 0.30. Use adapter: :lexxy or :trix"
  end

  def test_height_raises_because_only_quill_used_it
    error = assert_raises(ArgumentError) { UI::WysiwygComponent.new(name: "body", height: 400) }

    assert_includes error.message, "height: went with Quill"
  end

  # --- AAA semantic tokens (the design-token guarantee), not raw Tailwind ---

  def test_renders_with_aaa_semantic_tokens
    render_inline(UI::WysiwygComponent.new(name: "body"))

    # Wrapper + editor use semantic surface/border/text tokens, never raw palette.
    assert_selector "div.bg-surface-raised.border-border-strong"
    assert_selector "trix-editor.text-text-body", visible: :all
    # Toolbar buttons use the semantic body/heading text tokens.
    assert_selector "button.text-text-body", visible: :all
  end

  # The aria-pressed active surface is a `&`/`[`-style arbitrary variant; assert it
  # via a substring class match (the literal class carries brackets).
  def test_toolbar_button_active_surface_keys_off_aria_pressed
    render_inline(UI::WysiwygComponent.new(name: "body"))

    assert_selector "button[class*='aria-pressed:bg-surface-sunken']", visible: :all
  end

  # Regression guard: the ring/outline-none anti-patterns must never come back.
  def test_no_box_shadow_ring_or_outline_none
    render_inline(UI::WysiwygComponent.new(name: "body"))
    html = page.native.to_html

    refute_includes html, "focus-visible:ring-"
    refute_includes html, "focus:ring-"
    refute_includes html, "outline-none"
  end

  # --- Fail loud on a bad enum ---

  def test_unknown_adapter_raises
    assert_raises(ArgumentError) do
      render_inline(UI::WysiwygComponent.new(name: "body", adapter: :bogus))
    end
  end

  # --- html_attrs passthrough onto the root, matching the sibling components ---

  def test_passes_through_html_attrs_onto_the_root
    render_inline(UI::WysiwygComponent.new(name: "body", title: "Story", data: {testid: "wysiwyg", controller: "story"}))

    assert_selector "div[title='Story'][data-testid='wysiwyg'][data-controller='wysiwyg story']"
  end

  # As every other field does, so a <label for> finds it.
  def test_the_id_goes_to_the_editor
    render_inline(UI::WysiwygComponent.new(name: "post[body]", id: "story"))

    assert_selector "trix-editor#story", visible: :all
    render_inline(UI::WysiwygComponent.new(name: "post[body]"))

    assert_selector "trix-editor#post_body", visible: :all
  end

  # Trix's own styles come after Tailwind's, so only an important class beats them.
  def test_text_stays_readable_over_trix_own_colours
    render_inline(UI::WysiwygComponent.new(name: "body"))

    assert_includes page.find("input[type=url]", visible: :all)[:class].split, "bg-surface-raised!"
    assert_includes page.find("trix-editor", visible: :all)[:class].split, "empty:before:text-text-muted!"
    assert_includes page.find("trix-editor", visible: :all)[:class].split, "[&_[style*=highlight]]:bg-interactive-subtle!"
  end

  def test_lists_and_links_look_like_lists_and_links
    render_inline(UI::WysiwygComponent.new(name: "body"))

    classes = page.find("trix-editor", visible: :all)[:class].split

    assert_empty %w[[&_a]:underline [&_ul]:list-disc [&_ol]:list-decimal] - classes
  end

  def test_an_invalid_field_shows_it
    render_inline(UI::WysiwygComponent.new(name: "body", invalid: true))

    assert_selector "div.border-2.border-danger trix-editor[aria-invalid='true']", visible: :all
  end

  # A caller-supplied class merges onto the root without clobbering the wrapper tokens.
  def test_merges_caller_class_onto_the_root
    render_inline(UI::WysiwygComponent.new(name: "body", class: "mt-4"))

    assert_selector "div.mt-4.bg-surface-raised"
  end
end
