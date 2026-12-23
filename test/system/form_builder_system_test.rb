# frozen_string_literal: true

require "system_test_helper"
require "active_model"
%w[label form_field input].each { |name| load_component name, "#{name}_component.rb.tt" }
load_component "form_builder", "form_builder.rb.tt"

class TimedEvent
  include ActiveModel::Model

  attr_accessor :starts_at
end

BrowserHarness.scenario("form_builder/seconds") do
  event = TimedEvent.new(starts_at: Time.utc(2026, 12, 22, 9, 30, 15))
  builder = UI::FormBuilder.new(:event, event, ActionController::Base.new.view_context, {})
  morning = Time.utc(2026, 12, 22, 8)

  builder.time_field(:starts_at, id: "time", min: morning) +
    builder.datetime_field(:starts_at, id: "datetime", min: morning) +
    builder.time_field(:starts_at, id: "whole_minutes", min: morning, step: 60)
end

# A browser refuses to submit a time that is off its step, so only a browser can say it accepts this one.
class FormBuilderSystemTest < BrowserTestCase
  def setup
    super
    visit_scenario("form_builder/seconds")
  end

  def test_a_stored_time_with_seconds_can_be_submitted
    assert valid?("time")
    assert valid?("datetime")
  end

  def test_the_browser_would_block_it_without_our_step
    refute valid?("whole_minutes")
  end

  private

  def valid?(id) = page.evaluate_script("document.getElementById('#{id}').checkValidity()")
end
