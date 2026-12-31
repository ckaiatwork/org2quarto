-- Org puts #+ATTR_HTML: :width on the figure, not the image. Markdown has no
-- figure attributes, so pandoc would fall back to raw HTML, which Quarto's
-- Typst output drops. Move the width onto the image inside the figure.
function Figure(fig)
  local width = fig.attributes.width
  if not width then
    return nil
  end
  fig.attributes.width = nil
  return fig:walk({
    Image = function(img)
      img.attributes.width = img.attributes.width or width
      return img
    end,
  })
end
