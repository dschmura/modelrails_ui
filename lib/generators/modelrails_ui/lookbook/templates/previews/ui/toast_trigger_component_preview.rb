# frozen_string_literal: true

module UI
  # # Toast Trigger
  #
  # A button that shows a toast you wrote in the page, with no request to the server.
  #
  # ## Use when
  # - Pressing a button only needs a short answer, and the page already knows it.
  #
  # ## Don't use when
  # - The server decides what to say. Send the toast from there. See `toaster`.
  # - People need the text later. Put it on the page.
  #
  # ## Accessibility contract
  # - **Guarantees:** a real button, at least 44px high.
  # - **You supply:** the button's text, and a live region that is on the page from the
  #   start. `toaster` is one.
  #
  # ## Related
  # `toaster` · `button` · `alert`
  # @logical_path Feedback & Status
  class ToastTriggerComponentPreview < ViewComponent::Preview
    include UIHelper

    # The toast is in the page already, in a `<template>`.
    def default
    end
  end
end
