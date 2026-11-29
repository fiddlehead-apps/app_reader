// Renders the markdown payload embedded in the page. Loaded as a WKUserScript after marked.umd.js.
(function () {
  "use strict";

  window.setScale = function (scale) {
    document.documentElement.style.setProperty("--scale", String(scale));
  };

  function escapeHTML(text) {
    return text.replace(/[&<>"]/g, function (c) {
      return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c];
    });
  }

  // GitHub style heading anchors, so "#some-heading" links work.
  function slug(text) {
    return text
      .trim()
      .toLowerCase()
      .replace(/[^\p{L}\p{N}\s_-]/gu, "")
      .replace(/\s+/g, "-");
  }

  function frontMatterHTML(frontMatter, label) {
    var rows = [];
    var simple = frontMatter.split("\n").every(function (line) {
      if (!line.trim()) return true;
      var match = /^([\w .-]+):\s*(.*)$/.exec(line);
      if (!match) return false;
      rows.push("<tr><th>" + escapeHTML(match[1]) + "</th><td>" + escapeHTML(match[2]) + "</td></tr>");
      return true;
    });
    var body = simple && rows.length
      ? "<table>" + rows.join("") + "</table>"
      : "<pre>" + escapeHTML(frontMatter) + "</pre>";
    return '<details class="front-matter"><summary>' + escapeHTML(label) + "</summary>" + body + "</details>";
  }

  // Markdown may contain raw HTML. The page must never run script from a document,
  // because script could post arbitrary hrefs to the native "link" handler without a tap.
  var BLOCKED_ELEMENTS =
    "script, iframe, frame, frameset, object, embed, applet, base, meta, link, form, portal";
  var UNSAFE_URL = /^(?:javascript:|vbscript:|data:text\/html)/i;

  function sanitize(root) {
    root.querySelectorAll(BLOCKED_ELEMENTS).forEach(function (element) {
      element.remove();
    });
    root.querySelectorAll("*").forEach(function (element) {
      Array.prototype.slice.call(element.attributes).forEach(function (attribute) {
        var name = attribute.name.toLowerCase();
        // Browsers ignore whitespace and control characters inside URL schemes.
        var value = attribute.value.replace(/[\u0000- ]/g, "");
        if (name.indexOf("on") === 0 || name === "srcdoc" || UNSAFE_URL.test(value)) {
          element.removeAttribute(attribute.name);
        }
      });
    });
  }

  var payloadElement = document.getElementById("payload");
  var content = document.getElementById("content");
  if (!payloadElement || !content) return;
  var payload = {};
  try {
    payload = JSON.parse(payloadElement.textContent) || {};
  } catch (error) {}
  var markdown = typeof payload.markdown === "string" ? payload.markdown : "";
  window.setScale(payload.scale || 1);

  var label = typeof payload.metadataLabel === "string" ? payload.metadataLabel : "Metadata";
  var html = typeof payload.frontMatter === "string" && payload.frontMatter ? frontMatterHTML(payload.frontMatter, label) : "";
  try {
    html += marked.parse(markdown, { gfm: true, breaks: false });
  } catch (error) {
    html += "<pre>" + escapeHTML(markdown) + "</pre>";
  }
  // Parse into an inert template first: nothing in it loads or runs until it is sanitized.
  var template = document.createElement("template");
  template.innerHTML = html;
  sanitize(template.content);
  content.replaceChildren(template.content);

  // Heading ids are unique even when a heading's own slug looks like a numbered duplicate.
  var used = {};
  content.querySelectorAll("h1, h2, h3, h4, h5, h6").forEach(function (heading) {
    var base = slug(heading.textContent) || "section";
    var id = base;
    for (var n = 1; used[id]; n++) id = base + "-" + n;
    used[id] = true;
    heading.id = id;
  });

  content.querySelectorAll("li > input[type=checkbox]").forEach(function (box) {
    box.disabled = true;
    box.parentElement.classList.add("task");
  });

  content.querySelectorAll("table").forEach(function (table) {
    if (table.closest(".front-matter")) return;
    var wrapper = document.createElement("div");
    wrapper.className = "table-scroll";
    table.parentNode.insertBefore(wrapper, table);
    wrapper.appendChild(table);
  });

  document.addEventListener("click", function (event) {
    var link = event.target.closest("a[href]");
    if (!link) return;
    var href = link.getAttribute("href");
    event.preventDefault();
    if (href.charAt(0) === "#") {
      var target = document.getElementById(decodeURIComponent(href.slice(1)));
      if (target) target.scrollIntoView({ behavior: "smooth", block: "start" });
      return;
    }
    window.webkit.messageHandlers.link.postMessage(href);
  });
})();
