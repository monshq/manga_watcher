// Replaces images that failed to load with the one from their data-fallback attribute.
// An inline onerror handler is not allowed by the content security policy.
const showFallback = (img) => {
  const { fallback } = img.dataset
  if (fallback && img.getAttribute("src") !== fallback) img.src = fallback
}

const bindImageFallback = () => {
  // error events don't bubble, but can be captured
  window.addEventListener("error", ({ target }) => {
    if (target instanceof HTMLImageElement) showFallback(target)
  }, true)

  // Images that failed before this script ran. Lazy images that are not requested yet
  // can look the same, so the url is checked again.
  document.querySelectorAll("img[data-fallback]").forEach(img => {
    if (!img.complete || img.naturalWidth > 0) return
    const src = img.getAttribute("src")
    const probe = new Image()
    probe.onerror = () => { if (img.getAttribute("src") === src) showFallback(img) }
    probe.src = src
  })
}

export { bindImageFallback }
