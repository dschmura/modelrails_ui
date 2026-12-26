# frozen_string_literal: true

# This lane has no stylesheet, but classes decide where a panel opens and how high it gets.
# This writes the CSS Tailwind would for the classes a component rendered, and nothing else.
module ClassStyles
  NAMED = {
    "fixed" => "position: fixed", "flex" => "display: flex", "w-full" => "width: 100%",
    "p-1" => "padding: 0.25rem", "mt-1" => "margin-top: 0.25rem", "mb-1" => "margin-bottom: 0.25rem",
    "h-11" => "height: 2.75rem", "min-h-input" => "min-height: 2.75rem",
    "overflow-hidden" => "overflow: hidden", "overflow-x-hidden" => "overflow-x: hidden",
    "overflow-y-auto" => "overflow-y: auto", "overflow-x-auto" => "overflow-x: auto", "translate-y-[-50%]" => "translate: -50% -50%"
  }.freeze
  SUPPORTS = "supports-[position-area:bottom]:"
  SIZES = {"max-h" => "max-height", "min-w" => "min-width", "top" => "top", "left" => "left"}.freeze
  # From install/templates/modelrails_ui.css: a promoted panel drops the browser's own box.
  RESET = "* { box-sizing: border-box } body { margin: 0 } " \
          "[data-top-layer] { inset: auto; margin: 0; border: 0; padding: 0 }"

  module_function

  def with_styles(html)
    names = html.scan(/class="([^"]*)"/).flatten.flat_map { |value| CGI.unescapeHTML(value).split }.uniq
    plain, supported = names.partition { |name| !name.start_with?(SUPPORTS) }
    "<style>#{RESET} #{rules(plain)} @supports (position-area: bottom) { #{rules(supported)} }</style>".html_safe + html
  end

  def rules(names)
    names.filter_map do |name|
      declared = declaration(name.delete_prefix(SUPPORTS))
      "[class~='#{name}'] { #{declared} }" if declared
    end.join(" ")
  end

  def declaration(name)
    return NAMED[name] if NAMED.key?(name)

    property, value = name.match(/\A\[([\w-]+):(.+)\]\z/)&.captures || name.match(/\A(max-h|min-w|top|left)-\[(.+)\]\z/)&.captures
    "#{SIZES.fetch(property, property)}: #{value.tr("_", " ").gsub(/(?<=[\w%])-(?=\d|anchor-size)/, " - ")}" if property
  end
end
