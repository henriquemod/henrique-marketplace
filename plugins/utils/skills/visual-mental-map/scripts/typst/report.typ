// Draws the document.json that build_output.py writes. Python owns the page
// geometry and every quality check that needs the LikeC4 model; this file
// only measures, places, and fails loudly when planned content does not fit.

#let doc = json(sys.inputs.at("document", default: "/assets/document.json"))
#let L = doc.labels
#let measure-only = sys.inputs.at("measure-only", default: "false") == "true"

#let ink = rgb("#243343")
#let muted = rgb("#42566a")
#let accent = rgb("#2563eb")
#let hairline = rgb("#c6d0d8")
#let tint = rgb("#eef4fb")
#let serif = "Source Serif 4"
#let sans = "Inter"
#let pt(v) = v * 1pt

#set document(title: doc.title, date: none)
#set text(font: serif, size: 10.5pt, fill: ink, lang: doc.lang, hyphenate: true,
  ..if doc.region != none { (region: doc.region) } else { (:) })
#set par(justify: false, leading: 0.42em, spacing: 6pt)
#set block(above: 0pt, below: 0pt)
#show heading: set text(font: sans, fill: ink, hyphenate: false)
#show heading: set par(justify: false)
#show heading.where(level: 1): it => block(text(size: 23pt, weight: "bold", it.body))
#show heading.where(level: 2): it => block(text(size: 14pt, weight: "semibold", it.body))
#show link: set text(fill: accent)
#show outline.entry: set text(font: sans, size: 10pt)

#let small-label(body) = text(font: sans, size: 8pt, weight: "semibold", fill: muted, tracking: 0.08em, upper(body))

#let running-header(opening: none) = context {
  if counter(page).get().first() > 1 {
    let seen = query(selector(heading.where(level: 2)).before(here()))
    set text(font: sans, size: 8pt, fill: muted)
    grid(columns: (1fr, auto), align: (left, right), doc.short_title,
      if opening != none { opening } else if seen.len() > 0 { seen.last().body } else { [] })
    v(5pt)
    line(length: 100%, stroke: 0.5pt + hairline)
  }
}

#let running-footer = context {
  set text(font: sans, size: 8pt, fill: muted)
  align(right, counter(page).display("1 / 1", both: true))
}

// Legend swatches: rough silhouettes of the LikeC4 shapes, not the renderer's art.

#let element-swatch(e) = {
  let f = rgb(e.fill)
  let s = rgb(e.stroke)
  let w = 22pt
  let h = 14pt
  let base = rect(width: w, height: h, fill: f, stroke: 0.6pt + s, radius: 2pt)
  box(width: w, height: h, {
    if e.multiple { place(dx: 3pt, dy: -3pt, rect(width: w, height: h, fill: f.lighten(35%), stroke: 0.6pt + s, radius: 2pt)) }
    if e.shape == "person" {
      place(base)
      place(right + bottom, dx: -3pt, dy: 1pt, circle(radius: 3pt, fill: white.transparentize(45%)))
    } else if e.shape == "browser" {
      place(base)
      place(top, rect(width: w, height: 3.5pt, fill: s, radius: (top: 2pt)))
    } else if e.shape == "mobile" {
      place(center, rect(width: 9pt, height: h, fill: f, stroke: 0.6pt + s, radius: 2.5pt))
    } else if e.shape == "cylinder" or e.shape == "storage" {
      place(center, rect(width: 15pt, height: h, fill: f, stroke: (left: 0.6pt + s, right: 0.6pt + s)))
      place(center + bottom, ellipse(width: 15pt, height: 5pt, fill: f, stroke: 0.6pt + s))
      place(center + top, ellipse(width: 15pt, height: 5pt, fill: f.lighten(20%), stroke: 0.6pt + s))
    } else if e.shape == "queue" {
      place(horizon, rect(width: w, height: 10pt, fill: f, stroke: (top: 0.6pt + s, bottom: 0.6pt + s)))
      place(right + horizon, ellipse(width: 5pt, height: 10pt, fill: f.lighten(20%), stroke: 0.6pt + s))
    } else if e.shape == "bucket" {
      place(polygon(fill: f, stroke: 0.6pt + s, (0pt, 0pt), (w, 0pt), (w - 3pt, h), (3pt, h)))
    } else if e.shape == "document" {
      place(polygon(fill: f, stroke: 0.6pt + s, (0pt, 0pt), (w, 0pt), (w, h),
        (0.75 * w, h + 1pt), (0.5 * w, h), (0.25 * w, h - 1pt), (0pt, h)))
    } else if e.shape == "component" {
      place(base)
      place(left + top, dx: -2pt, dy: 3pt, rect(width: 5pt, height: 2.5pt, fill: s))
      place(left + top, dx: -2pt, dy: 8pt, rect(width: 5pt, height: 2.5pt, fill: s))
    } else {
      place(base)
    }
  })
}

#let head-mark(kind, c) = {
  let filled = kind in ("normal", "diamond", "dot", "vee")
  let fill = if filled { c } else { white }
  if kind == "none" { [] }
  else if kind in ("diamond", "odiamond") { polygon(fill: fill, stroke: 0.9pt + c, (0pt, 3pt), (4pt, 0pt), (8pt, 3pt), (4pt, 6pt)) }
  else if kind in ("dot", "odot") { circle(radius: 2.5pt, fill: fill, stroke: 0.9pt + c) }
  else if kind == "crow" { polygon(stroke: 0.9pt + c, (0pt, 3pt), (6pt, 0pt), (0pt, 3pt), (6pt, 6pt)) }
  else if kind in ("open", "vee") { polygon(stroke: 0.9pt + c, fill: if kind == "vee" { c } else { none }, (0pt, 0pt), (6pt, 3pt), (0pt, 6pt), (2pt, 3pt)) }
  else { polygon(fill: fill, stroke: 0.9pt + c, (0pt, 0pt), (6pt, 3pt), (0pt, 6pt)) }
}

#let relationship-swatch(r) = {
  let c = rgb(r.color)
  let dash = if r.line == "dotted" { "dotted" } else if r.line == "dashed" { "dashed" } else { none }
  box(width: 28pt, height: 8pt, {
    place(left + horizon, line(length: 21pt, stroke: (paint: c, thickness: 1.2pt, dash: dash)))
    place(right + horizon, head-mark(r.head, c))
  })
}

#let legend(item) = {
  set par(justify: false)
  set text(font: sans, size: 9pt)
  let rows(entries, swatch) = grid(columns: (auto, 1fr), column-gutter: 8pt, row-gutter: 5pt, align: (center + horizon, left + horizon),
    ..entries.map(e => (swatch(e), text(fill: muted, e.notation))).flatten())
  block(width: 100%, {
    small-label(L.legend)
    v(6pt)
    if item.elements.len() > 0 { rows(item.elements, element-swatch) }
    if item.relationships.len() > 0 {
      v(6pt)
      rows(item.relationships, relationship-swatch)
    }
  })
}

#let caption-block(f) = {
  set par(justify: false)
  set text(font: sans, size: 9.5pt, fill: muted)
  block({
    par([#text(weight: "semibold", fill: ink)[#L.figure #f.number.] #f.caption])
    if f.scope != "" {
      par(if doc.style == "imrad" { [#text(weight: "semibold")[#L.limits:] #f.scope] } else { f.scope })
    }
    if f.at("key", default: none) != none {
      v(8pt)
      legend(f.key)
    }
  })
}

#let render(item) = {
  let k = item.kind
  if k == "title" { heading(level: 1, outlined: false, item.text) }
  else if k == "summary" {
    if doc.style == "pyramid" {
      block(width: 100%, fill: tint, stroke: (left: 2.5pt + accent), inset: (x: 10pt, y: 8pt), {
        small-label(L.answer)
        v(3pt)
        stack(dir: ttb, spacing: 6pt, ..item.paragraphs.map(p => block(width: 100%, par(p))))
      })
    } else { stack(dir: ttb, spacing: 6pt, ..item.paragraphs.map(p => block(width: 100%, par(p)))) }
  }
  else if k == "heading" {
    heading(level: 2, if item.number != none { [#item.number#h(0.45em)#item.text] } else { item.text })
  }
  else if k == "paragraph" { par(item.text) }
  else if k == "bullet" { list(marker: text(fill: accent)[•], item.text) }
  else if k == "citations" {
    block(text(font: sans, size: 9pt, fill: muted,
      item.refs.map(r => link(label("source-" + str(r.number)))[[#r.number]]).join(h(0.5em))))
  }
  else if k == "takeaway" {
    block(width: 100%, stroke: (left: 2pt + accent), inset: (left: 10pt, y: 3pt), par(item.text))
  }
  else if k == "bridge" {
    if doc.style == "narrative" { block(width: 100%, align(center, text(style: "italic", fill: muted, item.text))) }
    else { par(text(style: "italic", fill: muted, item.text)) }
  }
  else if k == "sources_title" { heading(level: 2, L.sources) }
  else if k == "source" {
    let title = if item.url != none { link(item.url, item.title) } else { item.title }
    [#block(grid(columns: (22pt, 1fr),
      text(font: sans, size: 9pt, fill: muted)[[#item.number]],
      par(text(size: 9.5pt)[#title. #item.reference]))) #label("source-" + str(item.number))]
  }
  else if k == "legend" { legend(item) }
  else { panic("Unknown item kind " + k) }
}

#let block-gap(items, index) = {
  if index == 0 { 0pt }
  else {
    let kind = items.at(index).kind
    let previous = items.at(index - 1).kind
    if kind in ("heading", "sources_title") { 14pt }
    else if previous == "title" { 12pt }
    else if kind == "citations" { 3pt }
    else if kind == "bullet" and previous == "bullet" { 4pt }
    else if kind == "takeaway" { 8pt }
    else { 6pt }
  }
}

#let cell(page-no, c) = place(top + left, dx: pt(c.x), dy: pt(c.y),
  block(width: pt(c.w), height: pt(c.h), inset: 6pt, breakable: false, layout(size => {
    let context-name = "Page " + str(page-no) + ", cell " + str(c.order) + " (" + c.content.join(", ") + ")"
    let width = size.width
    let bodies = c.items.map(i => if i.kind == "figure" { caption-block(i) } else { render(i) })
    let sizes = bodies.map(b => measure(block(width: width, b)))
    let gaps = c.items.enumerate().map(((index, _)) => block-gap(c.items, index))
    let text-height = sizes.map(s => s.height).sum(default: 0pt)
    let used = text-height + gaps.sum(default: 0pt)
    let idx = c.items.position(i => i.kind == "figure")
    let image-size = (0pt, 0pt)
    let label-box = none
    if idx != none {
      let f = c.items.at(idx)
      let avail = size.height - used - 6pt
      if avail <= 0pt and not measure-only { panic(context-name + ": caption and prose leave no room for the graph") }
      let scale = calc.max(0, calc.min(width / pt(f.px.at(0)), avail / pt(f.px.at(1)), 0.5))
      label-box = f.native_label_h * 2 * scale
      if f.native_label_h > 0 and label-box < 14 and not measure-only {
        panic(context-name + ": graph " + f.view + " has an estimated label box of " + str(calc.round(label-box, digits: 1))
          + "pt. Enlarge its cell or reflow the graph; minimum is 14pt.")
      }
      image-size = (pt(f.px.at(0)) * scale, pt(f.px.at(1)) * scale)
      used += image-size.at(1) + 6pt
    }
    if used > size.height and idx == none and not measure-only {
      panic(context-name + ": text needs " + repr(used) + ", cell has " + repr(size.height) + ". Enlarge or split the cell; do not shrink type.")
    }
    let cursor = 0pt
    let blocks = ()
    for (index, item) in c.items.enumerate() {
      cursor += gaps.at(index)
      let body = bodies.at(index)
      let height = sizes.at(index).height
      if item.kind == "figure" {
        let (iw, ih) = image-size
        let drawing = if measure-only { rect(width: iw, height: ih, stroke: none) }
          else { image(item.image, width: iw, height: ih, alt: item.alt) }
        body = stack(dir: ttb, spacing: 6pt, block(width: width, align(center, drawing)), block(width: width, body))
        height += ih + 6pt
      }
      place(top + left, dy: cursor, block(width: width, breakable: false, body))
      blocks.push((ref: item.at("ref", default: c.content.first()), kind: item.kind,
        width_pt: width / 1pt, height_pt: height / 1pt, y_pt: cursor / 1pt, gap_pt: gaps.at(index) / 1pt,
        heading_limit_pt: if item.kind in ("heading", "title") {
          measure(block(width: width, render((..item, text: [Ag#linebreak()Ag#linebreak()Ag])))).height / 1pt
        } else { none }))
      cursor += height
    }
    [#metadata((page: page-no, order: c.order, content: c.content, text_height_pt: text-height / 1pt,
      blocks: blocks, image_pt: image-size.map(v => v / 1pt), label_box_pt: label-box,
      used_height_fraction: used / size.height)) <cell-layout>]
  })))

#let measure-group(group) = {
  let width = pt(group.width_pt)
  let height = 0pt
  let labels-fit = true
  for (index, item) in group.items.enumerate() {
    height += block-gap(group.items, index)
    if item.kind == "figure" {
      let required-scale = if item.native_label_h > 0 { 7 / item.native_label_h } else { 0.5 }
      let scale = calc.min(width / pt(item.px.at(0)), required-scale, 0.5)
      if item.native_label_h > 0 and item.native_label_h * 2 * scale < 14 { labels-fit = false }
      height += pt(item.px.at(1)) * scale + 6pt + measure(block(width: width, caption-block(item))).height
    } else { height += measure(block(width: width, render(item))).height }
  }
  [#metadata((name: group.name, content: group.content, pages: group.pages, width_pt: group.width_pt,
    available_height_pt: group.available_height_pt, height_pt: height / 1pt, labels_fit: labels-fit)) <group-layout>]
}

#set page(paper: "a4", margin: 48pt, header: running-header(), footer: running-footer,
  header-ascent: 14pt, footer-descent: 16pt)

#if doc.cover {
  page(header: none, footer: none, {
    v(1fr)
    text(font: sans, size: 30pt, weight: "bold", doc.title)
    v(14pt)
    line(length: 64pt, stroke: 1.5pt + accent)
    v(16pt)
    if doc.at("subtitle", default: none) != none { text(size: 12.5pt, doc.subtitle) }
    v(1fr)
    if doc.date != none {
      grid(columns: (auto, 1fr), column-gutter: 14pt, small-label(L.date), doc.date)
    }
    v(36pt)
  })
}

#if doc.toc {
  page(header: none, {
    text(font: sans, size: 14pt, weight: "semibold", L.contents)
    v(12pt)
    outline(title: none, target: heading.where(level: 2), indent: 0pt)
  })
}

#for p in doc.pages {
  let first = p.cells.first().items.first()
  let opening = if p.at("opening", default: none) != none { p.opening } else if first.kind == "heading" {
    if first.number != none { [#first.number#h(0.45em)#first.text] } else { first.text }
  } else if first.kind == "sources_title" { L.sources } else { none }
  page(flipped: p.orientation == "landscape", header: running-header(opening: opening), {
    for c in p.cells { cell(p.number, c) }
    if p.number == 1 {
      context { for group in doc.at("groups", default: ()) { measure-group(group) } }
    }
  })
}
