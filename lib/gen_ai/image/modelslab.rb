# frozen_string_literal: true

require 'faraday'

module GenAI
  class Image
    class ModelsLab < Base
      DEFAULT_SIZE = '1024x1024'
      API_BASE_URL = 'https://modelslab.com/api/v6'
      DEFAULT_MODEL = 'flux'

      def initialize(token:, options: {})
        build_client(token)
      end

      def generate(prompt, options = {})
        model = options[:model] || DEFAULT_MODEL
        url = '/v6/images/text2img'

        width, height = parse_size(options[:size])

        body = {
          key: token,
          prompt: prompt,
          model_id: model,
          width: width,
          height: height,
          samples: options[:samples] || 1,
          num_inference_steps: options[:num_inference_steps] || 30,
          guidance_scale: options[:guidance_scale] || 7.5,
          safety_checker: options[:safety_checker] || 'no'
        }

        body[:negative_prompt] = options[:negative_prompt] if options[:negative_prompt]
        body[:seed] = options[:seed] if options[:seed]

        response = client.post(url, body)

        if response['status'] == 'success'
          images = response['output'] || []
          build_result(
            raw: response,
            model: model,
            parsed: images.map { |url| fetch_image(url) }
          )
        else
          raise Error, response['message'] || 'Image generation failed'
        end
      end

      def edit(image, prompt, options = {})
        # ModelsLab image-to-image via img2img endpoint
        model = options[:model] || DEFAULT_MODEL
        url = '/v6/images/img2img'

        width, height = parse_size(options[:size])

        body = {
          key: token,
          prompt: prompt,
          model_id: model,
          width: width,
          height: height
        }

        response = client.post(url, body)

        build_result(
          raw: response,
          model: model,
          parsed: []
        )
      end

      private

      def build_client(token)
        @client = GenAI::Api::Client.new(url: API_BASE_URL, token: token)
      end

      def parse_size(size)
        size_str = size || DEFAULT_SIZE
        size_str.split('x').map(&:to_i)
      end

      def fetch_image(url)
        response = Faraday.get(url)
        response.body
      end
    end
  end
end
