module TitleCase
  class << self
    def call(text) = text.downcase.gsub(/\b(?<!['’])\p{L}|(?<=\b\p{L}['’])\p{L}|(?<=\bmc)\p{L}/, &:upcase)
  end
end
