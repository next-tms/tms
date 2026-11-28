class CountriesController < ApplicationController
  before_action :set_country

  etag { I18n.locale }

  def show = stale?(@country, @regions)

  private

  def set_country
    @country = Grid::ORM::Country.find(params[:id])
    @regions = @country.regions.order(:abbreviation)
  end
end
