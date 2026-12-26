# Markdown

Text that people typed, shown with its paragraphs, lists and emphasis. Use it for comments,
descriptions and notes from anyone, also from people you don't know.

## Installation

```bash
bin/rails g modelrails_ui:add markdown
```

Creates `app/components/ui/markdown_component.rb`, and adds `code_block`, which shows the code
that people type.

To show formatting, add [CommonMarker](https://github.com/gjtorikian/commonmarker) to your app:

```ruby
gem "commonmarker"
```

Versions 1.1 and newer, 2 and 3 work. Without the gem, or with an older one, people see the
text as it was typed, with its paragraphs and line breaks. No error is raised.

## Usage

```erb
<%= ui :markdown, text: @comment.body %>
```

A blank line starts a new paragraph, and a single line break stays a line break. Text that
is `nil` or blank renders nothing.

## What comes out

| Typed | Shown |
|---|---|
| `# Heading` | A heading, see below |
| `*soft*`, `**strong**`, `~~gone~~` | Emphasis, strong text, struck text |
| `- one`, `1. one` | Lists, also inside each other |
| `- [ ] one`, `- [x] two` | A list of tasks, each with an empty or a checked box |
| `> text` | A quote |
| `` `code` `` | Code in a sentence |
| `[text](https://example.com)`, `https://example.com` | A link |
| `![A cat](cat.png)` | The words "A cat". Images don't load |
| Three backticks around code, or four spaces before it | A [code block](code_block.md) with a copy button |
| Columns between `\|`, with a line of dashes under the first row | A table |
| `---` | A line across |
| `<b>`, `<script>` or any other HTML | The same characters, as text |

### Headings

Your page has headings of its own, so pass the level that comes next:

```erb
<h2>Comment by Dana</h2>
<%= ui :markdown, text: @comment.body, level: 3 %>
```

The top heading of the text gets that level and the others follow it. Nothing goes below
`h6`. When somebody types `#` and then `###`, the second one still comes directly below the
first.

## How it stays safe

CommonMarker's output is not trusted. The component reads it and builds new elements from its
own short list:

- An element that is not on the list goes and its text stays. `script` and `style` go with
  their text.
- No attribute is copied. Nobody can set an `id`, a `class`, a `style`, an `onclick` or a
  `data-controller` by typing it. Classes come from the component.
- A string marked `html_safe` gets the same treatment.

### Links

A link can go to `http`, `https`, `mailto`, or an address on your own site, such as `/posts/1`
or `#notes`. Any other link, such as `javascript:` or `data:`, leaves only its text. Hidden
characters and percent codes in the address are removed before the check.

An address that starts with `//` is refused too. It looks like a page of your site and goes to
another one. People can type `https://` in front.

Links to `http` and `https` get `rel="nofollow ugc noopener"`, so search engines know that a
visitor wrote them. A link without text shows its address.

Turbo can fetch a page of your site as soon as the pointer rests on a link to it. Typed links have
`data-turbo-prefetch="false"`, so your site is asked only when somebody follows one.

### Code

A code block takes the language after the backticks when it is one of these: bash, c, cpp,
csharp, css, diff, dockerfile, erb, go, html, java, javascript, json, jsx, kotlin, php, python,
ruby, rust, scss, sql, swift, toml, tsx, typescript, xml and yaml. Short names such as `rb`,
`js` and `sh` work. Any other word is left out, so nobody can write a name for the block.

Colors need the Rouge gem, see [code block](code_block.md). The first 5,000 characters of code
in a text can have them. Blocks after that show without colors and without the name of their
language, because long code can take a second or more to color.

### Tasks

The box in front of a task is a picture that says "Done" or "Not done". Nobody can check it, and
a form around the text doesn't send it.

### Tables

A wide table scrolls sideways in its own region, so the page doesn't. A header cell without
words becomes a plain cell.

### Text that is not shown

When nothing would be left to read, people see the text as it was typed. That covers a text that
is only a line (`---`), an empty task, an image without a description, or backticks that never
close.

In a longer text, these are not shown:

- `[Dana]: hello` on a line of its own. Markdown reads it as the address of a link named "Dana".
- A cell too many in a row of a table.
- An empty heading or an empty code block, and a link to your own site without text. Words
  after the backticks of an empty code block stay.
- What stands after the backticks of a block that has code, except a language from the list above.

### Quotes and lists inside each other

Four levels are indented. Deeper ones stay quotes and lists for a screen reader, but take no more
room, so nobody can make the page scroll sideways on a phone. A list number of three digits or
more stands inside the text, where it can't be cut.

### Images don't load

An image shows its description as text, also when it is on your own site. The owner of a
remote image can see who reads the page and when, and people who read a comment did not agree
to that. There is no option to turn images on.

## `markdown`, Action Text or `sanitize`

| | Who writes the text | What you store | What comes out |
|---|---|---|---|
| `markdown` | Anyone, in a plain text field | The characters they typed | Our own list of elements. HTML shows as text |
| Action Text | People in an editor with buttons (see [`wysiwyg`](wysiwyg.md)) | HTML from the editor | That HTML after Rails cleans it, with uploaded files |
| Rails' `sanitize`, or a helper of your own around it | Your team, or a program | HTML | The same HTML without the unsafe parts |

Don't pass the output of one to another. HTML given to `markdown` shows its tags.

## Limit the length when you save

Your app decides how much a person may store. A shorter text also keeps the page small: 20,000
characters can become 1 MB of HTML when every line is a task, and 100,000 can become 5 MB.

```ruby
validates :body, length: { maximum: 20_000 }
```

The component has limits of its own, so a text made to be slow can't stop the page. Over a
limit, people see the whole text as it was typed:

| Limit | Value |
|---|---|
| Characters | 100,000 |
| Quotes inside each other | 99 |
| Code blocks and tables together | 200 |
| Table cells | 5,000 |
| Lines, times the most `\|` in one line plus one | 100,000 |

The last one is about tables too: a short text can ask for millions of cells. It counts every
line, so 1,500 lines with 70 `|` in one of them are over it.

Lists are different. CommonMarker reads 50 inside each other and shows the markers of deeper ones
as text.

Each code block has two Tab stops, the code and its button, and each table has one. A text with
200 code blocks has 400 before the rest of the page. If people use a keyboard on a page with many
texts, link past them or allow shorter texts.

A page with many long texts still does the work for each of them. Cache what you show, for
example with `cache comment do`.

## API

| Option | Type | Default | Description |
|---|---|---|---|
| `text` | String | required | What the person typed |
| `level` | Integer | `2` | The level the top heading of the text gets, `1` to `6` |
| `**html_attrs` | Hash | — | Forwarded to the outer `<div>` |

## When to use

- People type more than one line and you show it to others: a comment, a description, a
  note.

## When not to use

- Your own team writes the text with HTML in it. This component shows the tags as text.
  Use Rails' `sanitize`, or a view.
- People write in an editor with buttons for bold and lists. That is Action Text: it
  stores HTML and shows it itself.
- The text needs its images. Use Action Text with uploads, so the files are your own.
- It is one line, such as a name or a title. Print it as it is.
- It is all code. Use [`code_block`](code_block.md).

## Accessibility contract

- **Guarantees:** real paragraphs, at least 7:1 on a page, a card or a sunken surface, and
  each paragraph, heading, list item and cell in the reading direction of its own words. A
  list, a quote and a table start on the side of their first letter.
- **Guarantees:** heading levels that never skip one.
- **Guarantees:** a table sits in a region that a keyboard can reach and scroll, with a name
  (`modelrails_ui.markdown.table`). Its header cells are real headers.
- **Guarantees:** each task box has a name (`modelrails_ui.markdown.done` and
  `modelrails_ui.markdown.not_done`).
- **You supply:** a heading or a label near it that says what the text is, and the `level:`
  that fits below it.
