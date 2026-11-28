# Be sure to restart your server when you modify this file.

# Add new inflection rules using the following format. Inflections
# are locale specific, and you may define rules for as many different
# locales as you wish. All of these examples are active by default:
# ActiveSupport::Inflector.inflections(:en) do |inflect|
#   inflect.plural /^(ox)$/i, "\\1en"
#   inflect.singular /^(ox)en/i, "\\1"
#   inflect.irregular "person", "people"
#   inflect.uncountable %w( fish sheep )
# end

# These inflection rules are supported but not enabled by default:
# ActiveSupport::Inflector.inflections(:en) do |inflect|
#   inflect.acronym "RESTful"
# end
ActiveSupport::Inflector.inflections(:en) do |inflect|
  inflect.acronym('ACH')
  inflect.acronym('API')
  inflect.acronym('BOL')
  inflect.acronym('BOLs')
  inflect.acronym('DSDC')
  inflect.acronym('EBOL')
  inflect.acronym('GraphiQL')
  inflect.acronym('GraphQL')
  inflect.acronym('HTTP')
  inflect.acronym('JWT')
  inflect.acronym('LLMs')
  inflect.acronym('LTL')
  inflect.acronym('MCP')
  inflect.acronym('NMFC')
  inflect.acronym('OAuth2')
  inflect.acronym('OFREP')
  inflect.acronym('ORM')
  inflect.acronym('PDF')
  inflect.acronym('PODs') # must come before "POD"
  inflect.acronym('POD') # must come before "PO"
  inflect.acronym('PO')
  inflect.acronym('SO')
  inflect.acronym('TMS')
  inflect.acronym('ZIP')
  inflect.uncountable('paid')
end
