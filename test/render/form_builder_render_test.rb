# frozen_string_literal: true

require "render_test_helper"
require "active_model"
load_component "label", "label_component.rb.tt"
load_component "form_field", "form_field_component.rb.tt"
load_component "input", "input_component.rb.tt"
load_component "textarea", "textarea_component.rb.tt"
load_component "file_input", "file_input_component.rb.tt"
load_component "select", "select_component.rb.tt"
load_component "error_summary", "error_summary_component.rb.tt"
load_component "form_builder", "form_builder.rb.tt"

# NOTE: FormBuilder is an ActionView::Helpers::FormBuilder, not a
# ViewComponent. These tests call its Rails-named field methods directly
# and assert on the returned HTML via Capybara, rather than going through
# ViewComponent's test helpers — each field method still renders real
# UI::* components internally through the current view context. See
# test/test_catalog_completeness.rb's NOT_A_VIEWCOMPONENT carve-out for how
# the catalog's render-test gate accounts for that.
class B1Article
  include ActiveModel::Model
  include ActiveModel::Attributes

  attribute :title, :string
  attribute :quantity, :integer
  attribute :body, :string
  attribute :terms, :boolean

  # ActiveModel::Attributes (unlike ActiveRecord::Base) does not define
  # `_before_type_cast` reader methods — that machinery is ActiveRecord-only.
  # A real ActiveRecord-backed form object gets this for free; this fixture
  # shim reproduces just enough of it so the builder's before_type_cast
  # fallback (see form_builder.rb.tt#field_value) is genuinely exercised.
  def quantity_before_type_cast
    @attributes["quantity"].value_before_type_cast
  end
end

# A record loaded from the database reports its attributes as NOT from the
# user, and its *_before_type_cast is the stored bytes — for an Active Record
# encrypted attribute, the ciphertext. The shim mirrors that pair of readers.
class B1LoadedArticle < B1Article
  def title_before_type_cast
    '{"p":"ciphertext"}'
  end

  def title_came_from_user?
    false
  end
end

# Active Record's time attributes: the reader gives the zone's wall time, and
# *_before_type_cast gives back whatever was assigned.
class B1Event
  include ActiveModel::Model

  attr_reader :starts_at_before_type_cast

  def starts_at=(value)
    @starts_at_before_type_cast = value
  end

  def starts_at
    value = starts_at_before_type_cast
    value.is_a?(String) ? Time.zone.parse(value) : value&.in_time_zone
  rescue ArgumentError
    nil
  end
end

# As loaded from the database: stored in UTC, and not from the user.
class B1LoadedEvent < B1Event
  def starts_at_came_from_user? = false
end

class FormBuilderRenderTest < ViewComponent::TestCase
  def builder(object = B1Article.new, object_name: :b1_article)
    UI::FormBuilder.new(object_name, object, vc_test_controller.view_context, {})
  end

  def page_for(html)
    Capybara::Node::Simple.new(html.to_s)
  end

  def event_builder(event) = builder(event, object_name: :b1_event)

  def in_new_york(&block) = Time.use_zone("America/New_York", &block)

  def value_of(event, helper, **options)
    page_for(event_builder(event).public_send(helper, :starts_at, options)).find("input")[:value]
  end

  def step_of(event, **options)
    page_for(event_builder(event).time_field(:starts_at, options)).find("input")[:step]
  end

  def rails_value_of(event, helper, **options)
    html = vc_test_controller.view_context.public_send(helper, :b1_event, :starts_at, object: event, **options)
    page_for(html).find("input")[:value]
  end

  # -- wrapped field wiring ---------------------------------------------------

  # An object-less builder (form_with url: — Rails sets object to FALSE, not
  # nil, so `object&.` does not short-circuit) must render every enhanced
  # helper without raising: error state is simply absent.
  def test_objectless_builder_renders_enhanced_helpers_without_raising
    b = builder(false, object_name: :prefs)
    html = b.select(:retention, [["30 days", 30]], {label: "Retention"})
    doc = Nokogiri::HTML4.fragment(html.to_s)

    assert doc.at_css("select.ui-select"), "select should render for an object-less builder"
    assert doc.at_css("label"), "label should render for an object-less builder"

    summary = b.error_summary

    assert_nil summary, "error_summary must be a no-op with no errors object"
  end

  def test_text_field_binds_label_control_and_id_together
    page = page_for(builder.text_field(:title))

    assert page.has_css?("label[for='b1_article_title']", text: "Title")
    assert page.has_css?("[data-slot='control'] input#b1_article_title[type='text'][name='b1_article[title]']")
  end

  def test_help_renders_a_hint_below_the_control_wired_via_describedby
    page = page_for(builder.text_field(:title, help: "Shown on invoices"))

    assert page.has_css?("p#b1_article_title-hint", text: "Shown on invoices")
    assert page.has_css?("input[aria-describedby='b1_article_title-hint']")
  end

  def test_field_with_errors_renders_plain_error_paragraph_error_first_describedby
    article = B1Article.new
    article.errors.add(:title, "can't be blank")
    page = page_for(builder(article).text_field(:title, help: "h"))

    assert page.has_css?("p#b1_article_title-error", text: "can't be blank")
    refute page.has_css?("p#b1_article_title-error[role='alert']")
    assert page.has_css?("input[aria-invalid='true'][aria-describedby='b1_article_title-error b1_article_title-hint']")
  end

  # -- aria-required only, never native -------------------------------------

  def test_required_marks_the_label_and_sets_aria_required_but_never_native_required
    page = page_for(builder.text_field(:title, required: true))

    assert page.has_css?("label span[aria-hidden='true']", text: "*")
    assert page.has_css?("input[aria-required='true']")
    refute page.has_css?("input[required]")
  end

  # -- value resolution -------------------------------------------------------

  def test_value_renders_the_reader_when_the_attribute_did_not_come_from_the_user
    article = B1LoadedArticle.new(title: "Hello")
    page = page_for(builder(article, object_name: :b1_article).text_field(:title))

    assert page.has_css?("input[value='Hello']"), "a loaded record's field must show the reader's value"
    refute page.has_css?("input[value='{\"p\":\"ciphertext\"}']"), "never the stored bytes"
  end

  def test_value_uses_before_type_cast_so_failed_numeric_input_survives_rerender
    article = B1Article.new
    article.quantity = "abc"
    page = page_for(builder(article).number_field(:quantity))

    assert page.has_css?("input[value='abc']")
  end

  def test_caller_value_wins_even_when_nil
    article = B1Article.new(title: "Stored")
    page = page_for(builder(article).text_field(:title, value: nil))

    refute page.has_css?("input[value]")
  end

  # -- options contract -------------------------------------------------------

  def test_builder_never_mutates_the_caller_options_hash
    frozen = {required: true, help: "h"}.freeze

    builder.text_field(:title, frozen) # raises FrozenError if the builder mutates

    assert_predicate frozen, :frozen?
  end

  def test_caller_id_nil_is_honoured_not_replaced
    page = page_for(builder.text_field(:title, id: nil))

    refute page.has_css?("input[id]")
  end

  def test_label_false_suppresses_the_label
    page = page_for(builder.text_field(:title, label: false))

    refute page.has_css?("label")
  end

  # -- labels -----------------------------------------------------------------

  def test_label_defaults_to_human_attribute_name
    assert_equal "Title", B1Article.human_attribute_name(:title)
    page = page_for(builder.text_field(:title))

    assert page.has_css?("label", text: "Title")
  end

  # -- objectless forms -------------------------------------------------------

  def test_objectless_builder_still_binds_label_and_control
    page = page_for(builder(nil, object_name: :search).text_field(:query))

    assert page.has_css?("label[for='search_query']")
    assert page.has_css?("input#search_query[name='search[query]']")
  end

  def test_objectless_builder_renders_without_errors_values_or_aria_invalid
    page = page_for(builder(nil, object_name: :search).text_field(:query))

    refute page.has_css?("input[aria-invalid]")
    refute page.has_css?("p")
  end

  # -- password / textarea ----------------------------------------------------

  def test_password_field_defaults_autocomplete_new_password
    page = page_for(builder.password_field(:title))

    assert page.has_css?("input[type='password'][autocomplete='new-password']")
  end

  def test_a_refused_password_is_not_sent_back
    article = B1Article.new(title: "s3cret")
    article.errors.add(:title, "is too short")
    html = builder(article).password_field(:title)

    assert_includes html, "is too short"
    refute_includes html, "s3cret"
  end

  def test_a_saved_secret_is_not_sent_back
    refute_includes builder(B1LoadedArticle.new(title: "s3cret")).password_field(:title), "s3cret"
  end

  def test_a_password_field_sends_the_value_the_caller_passes
    page = page_for(builder(B1Article.new(title: "saved")).password_field(:title, value: "chosen"))

    assert page.has_css?("input[type='password'][value='chosen']")
  end

  def test_text_area_renders_the_textarea_component_with_wiring
    article = B1Article.new(body: "Hello")
    page = page_for(builder(article).text_area(:body, help: "Markdown ok"))

    assert page.has_css?("textarea#b1_article_body[name='b1_article[body]'][aria-describedby='b1_article_body-hint']", text: "Hello")
  end

  def test_each_typed_input_renders_its_type
    %w[email url tel date search].each do |type|
      page = page_for(builder.public_send("#{type}_field", :title))

      assert page.has_css?("input[type='#{type}']"), "expected an input[type=#{type}]"
    end
  end

  # -- time and date-time -------------------------------------------------

  def test_time_field_and_datetime_field_are_wired_like_every_other_input
    {time_field: "time", datetime_field: "datetime-local"}.each do |helper, type|
      event = B1Event.new
      event.errors.add(:starts_at, "is in the past")
      page = page_for(event_builder(event).public_send(helper, :starts_at, help: "Local time", required: true))

      assert page.has_css?("label[for='b1_event_starts_at']", text: "Starts at")
      assert page.has_css?("[data-slot='control'] input#b1_event_starts_at.min-h-input[type='#{type}']" \
                           "[name='b1_event[starts_at]'][aria-invalid='true'][aria-required='true']" \
                           "[aria-describedby='b1_event_starts_at-error b1_event_starts_at-hint']")
      refute page.has_css?("input[required]")
    end
  end

  def test_datetime_local_field_is_the_same_helper
    event = B1Event.new

    assert_equal event_builder(event).datetime_field(:starts_at), event_builder(event).datetime_local_field(:starts_at)
  end

  def test_a_saved_time_shows_hours_and_minutes_in_the_local_zone
    in_new_york do
      event = B1LoadedEvent.new(starts_at: Time.utc(2026, 12, 22, 14, 30))

      assert_equal "09:30", value_of(event, :time_field)
      assert_equal "2026-12-22T09:30", value_of(event, :datetime_field)
    end
  end

  # Showing only minutes would zero the stored seconds on the next save.
  def test_stored_seconds_are_shown_so_saving_keeps_them
    in_new_york do
      event = B1LoadedEvent.new(starts_at: Time.utc(2026, 12, 22, 14, 30, 15))

      %i[time_field datetime_field].each do |helper|
        assert_equal rails_value_of(event, helper), value_of(event, helper)
      end
    end
  end

  def test_an_explicit_include_seconds_wins_and_matches_rails_own_format
    in_new_york do
      [15, 0].product(%i[time_field datetime_field], [true, false]).each do |seconds, helper, include_seconds|
        event = B1LoadedEvent.new(starts_at: Time.utc(2026, 12, 22, 14, 30, seconds))

        assert_equal rails_value_of(event, helper, include_seconds: include_seconds),
          value_of(event, helper, include_seconds: include_seconds)
      end
    end
  end

  def test_include_seconds_false_also_trims_what_was_typed
    event = B1Event.new(starts_at: "2026-12-22T09:30:15")

    assert_equal "2026-12-22T09:30", value_of(event, :datetime_field, include_seconds: false)
  end

  # Without a step, a browser accepts whole minutes only.
  def test_step_allows_seconds_whenever_they_are_shown
    with_seconds = B1LoadedEvent.new(starts_at: Time.utc(2026, 12, 22, 14, 30, 15))
    without = B1LoadedEvent.new(starts_at: Time.utc(2026, 12, 22, 14, 30))

    assert_equal "1", step_of(with_seconds)
    assert_equal "1", step_of(B1Event.new(starts_at: "09:30:15"))
    assert_equal "1", step_of(without, include_seconds: true)
  end

  def test_step_is_left_alone_when_only_minutes_show_or_the_caller_sets_it
    with_seconds = B1LoadedEvent.new(starts_at: Time.utc(2026, 12, 22, 14, 30, 15))

    assert_nil step_of(B1LoadedEvent.new(starts_at: Time.utc(2026, 12, 22, 14, 30)))
    assert_nil step_of(with_seconds, include_seconds: false)
    assert_equal "5", step_of(with_seconds, step: 5)
  end

  def test_step_allows_milliseconds_when_the_time_has_them
    assert_equal "0.001", step_of(B1LoadedEvent.new(starts_at: Time.utc(2026, 12, 22, 14, 30, 15.5r)))
  end

  # A max cut to the minute would sit before the value and block the form.
  def test_min_and_max_show_seconds_when_the_value_does
    time = Time.utc(2026, 12, 22, 14, 30, 15)
    input = page_for(event_builder(B1LoadedEvent.new(starts_at: time)).datetime_field(:starts_at, max: time)).find("input")

    assert_equal "2026-12-22T14:30:15", input[:max]
  end

  def test_include_seconds_never_reaches_the_input
    html = event_builder(B1Event.new).time_field(:starts_at, include_seconds: true)

    refute_includes html, "include_seconds"
  end

  def test_what_the_person_typed_comes_back
    in_new_york do
      assert_equal "2026-12-22T09:30", value_of(B1Event.new(starts_at: "2026-12-22T09:30"), :datetime_field)
      assert_equal "09:30:15", value_of(B1Event.new(starts_at: "09:30:15"), :time_field)
      assert_equal "half nine", value_of(B1Event.new(starts_at: "half nine"), :time_field)
    end
  end

  # A browser drops a value it cannot read, so these would show an empty field.
  def test_an_assigned_value_in_another_shape_is_formatted_in_the_local_zone
    in_new_york do
      ["2026-12-22 14:30:00 UTC", "2026-12-22T14:30:00Z", Time.utc(2026, 12, 22, 14, 30)].each do |assigned|
        assert_equal "2026-12-22T09:30", value_of(B1Event.new(starts_at: assigned), :datetime_field)
      end
    end
  end

  def test_an_empty_time_renders_no_value
    assert_nil value_of(B1Event.new, :time_field)
    assert_nil page_for(event_builder(nil).datetime_field(:starts_at)).find("input")[:value]
  end

  def test_a_callers_value_min_and_max_are_formatted_as_rails_does
    options = {value: Time.utc(2026, 1, 2, 3, 4), min: "2026-01-01 08:00", max: Time.utc(2026, 12, 31, 23, 59)}
    input = page_for(event_builder(B1Event.new).datetime_field(:starts_at, options.freeze)).find("input")

    assert_equal "2026-01-02T03:04", input[:value]
    assert_equal "2026-01-01T08:00", input[:min]
    assert_equal "2026-12-31T23:59", input[:max]
  end

  # -- file_field ---------------------------------------------------------

  def test_file_field_is_brought_in_line_with_the_no_native_required_rule
    # Named behavior change: base's old builder passed native required for files.
    page = page_for(builder.file_field(:title, required: true))

    assert page.has_css?("input[type='file'][aria-required='true']")
    refute page.has_css?("input[type='file'][required]")
  end

  def test_file_field_multiple_gets_an_array_name
    page = page_for(builder.file_field(:title, multiple: true))

    assert page.has_css?("input[type='file'][multiple][name='b1_article[title][]']")
  end

  # -- select ---------------------------------------------------------------

  def test_select_renders_native_select_with_translated_aria
    article = B1Article.new
    article.errors.add(:title, "can't be blank")
    # `select` renders through native Rails `select` (via `super`), whose choice
    # pairs are [text, value] (see options_for_select) — the OPPOSITE of
    # SelectComponent's own [value, label] convention. Confirmed by rendering:
    # [["a", "A"]] produces <option value="A">a</option>, not the reverse.
    page = page_for(builder(article).select(:title, [["A", "a"], ["B", "b"]], help: "Pick one"))

    assert page.has_css?("select#b1_article_title[aria-invalid='true']" \
                         "[aria-describedby='b1_article_title-error b1_article_title-hint']")
    assert page.has_css?("option[value='a']", text: "A")
  end

  def test_select_gets_gem_chrome_not_the_host_app_phantom_class
    page = page_for(builder.select(:title, [["a", "A"], ["b", "B"]]))

    assert page.has_css?("select.ui-select")
    # SelectComponent::BASE chrome, not the base-app-only `form-field` phantom class:
    refute page.has_css?("select.form-field")
  end

  def test_select_required_is_aria_only
    page = page_for(builder.select(:title, %w[a b], required: true))

    assert page.has_css?("select[aria-required='true']")
    refute page.has_css?("select[required]")
  end

  def test_select_required_in_html_options_is_converted_to_aria_only
    # The Rails signature a fork author will actually use: required in the
    # fourth (html_options) hash must not bypass the no-native-required contract.
    page = page_for(builder.select(:title, %w[a b], {}, {required: true}))

    assert page.has_css?("select[aria-required='true']")
    refute page.has_css?("select[required]")
  end

  def test_select_honours_caller_html_options
    page = page_for(builder.select(:title, %w[a b], {}, {"data-controller" => "auto-submit"}))

    assert page.has_css?("select[data-controller='auto-submit']")
  end

  def test_select_without_required_has_no_aria_required
    page = page_for(builder.select(:title, %w[a b]))

    refute page.has_css?("select[aria-required]")
  end

  # -- single checkbox --------------------------------------------------------

  def test_checkbox_row_is_one_44px_label_target_wrapping_input_and_caption
    page = page_for(builder.checkbox(:terms, label: "I accept the terms"))

    assert page.has_css?("label.min-h-input input[type='checkbox']#b1_article_terms")
    assert page.has_css?("label.min-h-input", text: "I accept the terms")
  end

  def test_checkbox_gains_the_error_path_base_never_had
    article = B1Article.new
    article.errors.add(:terms, "must be accepted")
    page = page_for(builder(article).checkbox(:terms))

    assert page.has_css?("p#b1_article_terms-error", text: "must be accepted")
    assert page.has_css?("input[type='checkbox'][aria-invalid='true']" \
                         "[aria-describedby='b1_article_terms-error']")
  end

  def test_checkbox_required_is_aria_only_with_a_decorative_mark
    page = page_for(builder.checkbox(:terms, required: true))

    assert page.has_css?("input[type='checkbox'][aria-required='true']")
    refute page.has_css?("input[type='checkbox'][required]")
    assert page.has_css?("label span[aria-hidden='true']", text: "*")
  end

  def test_checkbox_multiple_derives_the_value_suffixed_id_for_its_label
    page = page_for(builder.checkbox(:terms, {multiple: true}, "admin"))

    assert page.has_css?("input[type='checkbox']#b1_article_terms_admin")
  end

  def test_check_box_legacy_name_produces_identical_output
    assert_equal builder.checkbox(:terms).to_s, builder.check_box(:terms).to_s
  end

  def test_checkbox_help_renders_a_hint_paragraph_wired_via_describedby_not_a_help_attribute
    page = page_for(builder.checkbox(:terms, help: "Required before you can submit"))

    assert page.has_css?("p#b1_article_terms-hint", text: "Required before you can submit")
    assert page.has_css?("input[type='checkbox'][aria-describedby='b1_article_terms-hint']")
    refute page.has_css?("input[help]")
  end

  def test_checkbox_help_and_error_together_describedby_lists_error_first
    article = B1Article.new
    article.errors.add(:terms, "must be accepted")
    page = page_for(builder(article).checkbox(:terms, help: "Read the terms first"))

    assert page.has_css?("input[type='checkbox']" \
                         "[aria-describedby='b1_article_terms-error b1_article_terms-hint']")
    assert page.has_css?("p#b1_article_terms-hint", text: "Read the terms first")
    assert page.has_css?("p#b1_article_terms-error", text: "must be accepted")
  end

  def test_checkbox_explicit_id_nil_skips_describedby_wiring_without_degenerate_ids
    article = B1Article.new
    article.errors.add(:terms, "must be accepted")
    page = page_for(builder(article).checkbox(:terms, id: nil, help: "Read the terms first"))

    refute page.has_css?("[id='-error']")
    refute page.has_css?("[id='-hint']")
    refute page.has_css?("input[aria-describedby]")
  end

  def test_checkbox_explicit_id_nil_still_renders_the_hint_and_error_text
    # Only the id-derived wiring is skipped — the text itself still renders.
    article = B1Article.new
    article.errors.add(:terms, "must be accepted")
    page = page_for(builder(article).checkbox(:terms, id: nil, help: "Read the terms first"))

    assert page.has_css?("p", text: "must be accepted")
    assert page.has_css?("p", text: "Read the terms first")
  end

  # -- collections ------------------------------------------------------------

  ROLES = [["1", "Admin"], ["2", "Editor"]].freeze

  def test_collection_checkboxes_fieldset_carries_group_describedby
    article = B1Article.new
    article.errors.add(:title, "pick at least one")
    html = builder(article).collection_checkboxes(:title, ROLES, :first, :last, help: "Who can edit")
    page = page_for(html)

    assert page.has_css?("fieldset[aria-describedby='b1_article_title-error b1_article_title-hint']")
    assert page.has_css?("fieldset legend", text: "Title")
  end

  def test_collection_checkboxes_fieldset_carries_hint_and_error_paragraphs
    article = B1Article.new
    article.errors.add(:title, "pick at least one")
    html = builder(article).collection_checkboxes(:title, ROLES, :first, :last, help: "Who can edit")
    page = page_for(html)

    assert page.has_css?("p#b1_article_title-hint", text: "Who can edit")
    assert page.has_css?("p#b1_article_title-error", text: "pick at least one")
  end

  def test_collection_checkboxes_inputs_carry_aria_invalid_so_forms_mode_arrival_hears_the_state
    article = B1Article.new
    article.errors.add(:title, "pick at least one")
    page = page_for(builder(article).collection_checkboxes(:title, ROLES, :first, :last))

    assert_equal 2, page.all("input[type='checkbox'][aria-invalid='true']").size
  end

  def test_collection_rows_are_44px_label_targets
    page = page_for(builder.collection_checkboxes(:title, ROLES, :first, :last))

    assert_equal 2, page.all("fieldset label.min-h-input input[type='checkbox']").size
  end

  def test_collection_check_boxes_legacy_name_produces_identical_output
    assert_equal builder.collection_checkboxes(:title, ROLES, :first, :last).to_s,
      builder.collection_check_boxes(:title, ROLES, :first, :last).to_s
  end

  def test_collection_radio_buttons_mirror_the_checkbox_group_contract
    article = B1Article.new
    article.errors.add(:title, "pick one")
    page = page_for(builder(article).collection_radio_buttons(:title, ROLES, :first, :last))

    assert page.has_css?("fieldset[aria-describedby='b1_article_title-error']")
    assert_equal 2, page.all("fieldset label.min-h-input input[type='radio'][aria-invalid='true']").size
  end

  def test_collection_radio_buttons_keeps_checkbox_classes_when_caller_passes_a_class
    page = page_for(builder.collection_radio_buttons(:title, ROLES, :first, :last, {},
      {class: "auto-submit"}))

    # Caller class is additive, not a replacement — dropping CHECKBOX_CLASSES here
    # would leave radio rows unstyled and out of the accent color system.
    assert_equal 2, page.all("input[type='radio'].auto-submit.text-interactive").size
  end

  def test_collection_group_required_in_html_options_never_reaches_the_inputs
    # Same contract hole as select: required in the html_options hash would
    # otherwise emit native required on EVERY input in the group.
    page = page_for(builder.collection_radio_buttons(:title, ROLES, :first, :last, {},
      {required: true}))

    refute page.has_css?("input[required]")
    # It still means "this group is required": the legend gets the mark.
    assert page.has_css?("legend span[aria-hidden='true']", text: "*")
  end

  # -- per-item descriptions (#137) ---------------------------------------
  #
  # The collection-helper spelling of UI::RadioGroup's per-item `description:`.
  # A Struct rather than the [value, label] pairs above: the collection needs a
  # third readable attribute, and naming it makes the option's role obvious.
  RoleOption = Struct.new(:id, :name, :blurb)
  DESCRIBED_ROLES = [
    RoleOption.new("1", "Admin", "Can change billing and remove members."),
    RoleOption.new("2", "Editor", nil)
  ].freeze
  UNDESCRIBED_ROLES = [RoleOption.new("1", "Admin", nil), RoleOption.new("2", "Editor", nil)].freeze

  def described_group
    page_for(builder.collection_radio_buttons(:title, DESCRIBED_ROLES, :id, :name,
      description_method: :blurb))
  end

  def test_a_per_item_description_is_linked_to_its_own_input
    page = described_group

    described_by = page.find("input[type='radio'][value='1']")["aria-describedby"]

    refute_nil described_by, "a described option must point at its supporting line"
    assert page.has_css?("p##{described_by}", text: "Can change billing and remove members.")
  end

  # Inside the <label> the supporting line would become part of the radio's
  # accessible name and be announced AS the option; as a sibling linked by
  # aria-describedby it is read after the name. Same ruling as RadioGroup's.
  def test_a_per_item_description_is_never_inside_the_label
    page = described_group

    refute page.has_css?("label p"), "the description must sit outside the label"
    assert page.has_css?("label", text: "Admin")
  end

  # The 44px row target (WCAG 2.5.5) is the label wrapping input + caption;
  # adding a description must not shrink it back to the input alone.
  def test_a_described_row_keeps_its_44px_label_target
    page = described_group

    assert_equal 2, page.all("label.min-h-input input[type='radio']").size
  end

  def test_an_item_with_no_description_gets_no_supporting_line
    page = described_group

    assert_nil page.find("input[type='radio'][value='2']")["aria-describedby"]
    assert_equal 1, page.all("fieldset p").size
  end

  # The strongest statement that this is additive: when nothing describes an
  # option, passing description_method changes no byte of the output.
  def test_description_method_with_no_descriptions_is_byte_identical_to_omitting_it
    described = builder.collection_radio_buttons(:title, UNDESCRIBED_ROLES, :id, :name,
      description_method: :blurb).to_s
    plain = builder.collection_radio_buttons(:title, UNDESCRIBED_ROLES, :id, :name).to_s

    assert_equal plain, described
  end

  # -- submit -------------------------------------------------------------

  def test_submit_defaults_to_btn_primary
    page = page_for(builder.submit("Save"))

    assert page.has_css?("input[type='submit'].btn-primary")
  end

  def test_submit_caller_class_replaces_the_default_not_merges
    # Replace semantics: predictable, loud failure mode. A merge yields
    # "btn-primary btn-secondary" with stylesheet order deciding the winner.
    page = page_for(builder.submit("Save draft", class: "btn-secondary"))

    assert page.has_css?("input[type='submit'].btn-secondary")
    refute page.has_css?("input[type='submit'].btn-primary")
  end

  # -- error_summary shim ---------------------------------------------------

  def test_error_summary_renders_nothing_without_errors
    # ErrorSummaryComponent#render? returns false with no items, and
    # @template.render of a non-rendering component returns "" (not nil) on
    # this ViewComponent version — assert blank output, not identity-nil, so
    # the assertion states what actually happens rather than what would be
    # convenient.
    output = builder.error_summary

    assert_predicate output.to_s, :blank?
  end

  def test_error_summary_links_each_error_to_its_field
    article = B1Article.new
    article.errors.add(:title, "can't be blank")
    article.errors.add(:base, "is a duplicate")
    page = page_for(builder(article).error_summary)

    # Split shape: a role-less focus target wrapping the alert. One selector
    # covers both halves — the shape itself is pinned in the component's own test.
    assert page.has_css?("div[data-slot='error-summary'][tabindex='-1'][autofocus] div[role='alert']")
    assert page.has_css?("li a[href='#b1_article_title']", text: "Title can't be blank")
    assert page.has_css?("li", text: "is a duplicate")
  end

  def test_error_summary_does_not_link_the_base_error_to_a_field
    article = B1Article.new
    article.errors.add(:base, "is a duplicate")
    page = page_for(builder(article).error_summary)

    refute page.has_css?("li a[href='#b1_article_base']")
  end

  def test_error_summary_forwards_heading_level
    article = B1Article.new
    article.errors.add(:title, "can't be blank")
    page = page_for(builder(article).error_summary(heading_level: 3))

    assert page.has_css?("h3")
  end

  def test_error_summary_unlinked_renders_named_attributes_as_plain_items
    article = B1Article.new
    article.errors.add(:title, "can't be blank")
    article.errors.add(:body, "is too short")
    page = page_for(builder(article).error_summary(unlinked: [:title]))

    # The call site knows its own custom ids / unrendered fields; unlinked:
    # opts those attributes out of the derived-id anchors (#121).
    assert page.has_css?("li", text: "Title can't be blank")
    refute page.has_css?("li a[href='#b1_article_title']")
    assert page.has_css?("li a[href='#b1_article_body']", text: "Body is too short")
  end

  def test_error_summary_unlinked_accepts_strings
    article = B1Article.new
    article.errors.add(:title, "can't be blank")
    page = page_for(builder(article).error_summary(unlinked: %w[title]))

    refute page.has_css?("li a")
  end
end
