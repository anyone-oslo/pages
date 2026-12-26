# frozen_string_literal: true

module PagesCore
  module HeadTagsHelper
    META_IMAGE_SIZE = "1200x"

    def document_title_tag(separator: " - ")
      parts = [(document_title if respond_to?(:document_title)),
               PagesCore.config.site_name]
      tag.title(parts.compact_blank.uniq.join(separator))
    end

    def meta_image_url(image, size: META_IMAGE_SIZE)
      return if image.blank?
      return image unless image.is_a?(Image)

      dynamic_image_url(image, size:, format: DynamicImage::COMPATIBLE_FORMATS,
                               only_path: false)
    end

    def meta_image_type(image)
      return unless image.is_a?(Image)

      DynamicImage::FormatNegotiator.new(image)
                                    .negotiate(DynamicImage::COMPATIBLE_FORMATS)
                                    .content_type
    end

    def meta_image_size(image, size: META_IMAGE_SIZE)
      return unless image.is_a?(Image) && image.size?

      DynamicImage::ImageSizing.new(image).fit(size).floor
    end

    def pages_meta_tags(page = nil)
      safe_join(
        [(tag.meta(name: "robots", content: "noindex") if page&.skip_index?),
         meta_description_tag(meta_description(page)),
         meta_image_tag(meta_image(page)),
         open_graph_tags(page)].compact_blank, "\n"
      )
    end

    private

    def meta_description(record = nil)
      description = content_for(:meta_description)
      description ||= record.meta_description if record.try(&:meta_description?)
      return strip_tags(description).strip if description
      return unless record.try(&:excerpt?)

      Nokogiri::HTML5.fragment(record.excerpt.to_html).text.strip
    end

    def meta_description_tag(content)
      return if content.blank?

      tag.meta(name: "description", content:)
    end

    def meta_image(record = nil)
      meta_image_url(meta_image_source(record))
    end

    def meta_image_source(record = nil)
      content_for(:meta_image) ||
        record.try(:meta_image) || record.try(:image)
    end

    def meta_image_tag(href)
      return if href.blank?

      tag.link(rel: "image_src", href:)
    end

    def open_graph_description(record = nil)
      if content_for?(:open_graph_description)
        content_for(:open_graph_description)
      elsif record.try(:open_graph_description?)
        record.open_graph_description
      else
        meta_description(record)
      end
    end

    def open_graph_properties(record = nil)
      { type: "website",
        site_name: PagesCore.config(:site_name),
        title: open_graph_title(record),
        **open_graph_image_properties(record),
        description: open_graph_description(record)&.strip,
        url: request.url.dup.force_encoding(Encoding::UTF_8) }
    end

    def open_graph_image_properties(record = nil)
      image = meta_image_source(record)
      return { image: meta_image_url(image) } unless image.is_a?(Image)

      { image: meta_image_url(image),
        "image:type": meta_image_type(image),
        **open_graph_image_size(image),
        "image:alt": image.alternative.presence }
    end

    def open_graph_image_size(image)
      size = meta_image_size(image)
      return {} unless size

      { "image:width": size.x, "image:height": size.y }
    end

    def open_graph_tags(record = nil)
      safe_join(
        open_graph_properties(record)
          .compact
          .map { |name, content| tag.meta(property: "og:#{name}", content:) },
        "\n"
      )
    end

    def open_graph_title(record = nil)
      if content_for?(:open_graph_title)
        content_for(:open_graph_title)
      elsif record.try(:open_graph_title?)
        record.open_graph_title
      elsif respond_to?(:document_title)
        document_title
      end
    end
  end
end
