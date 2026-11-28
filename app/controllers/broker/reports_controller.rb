class Broker::ReportsController < Broker::BrokerController
  PREVIEW_LIMIT = 25

  before_action :build_report, only: %i[create new]
  before_action :set_report, only: %i[destroy edit show update]
  before_action :set_date_range, only: %i[create edit new show update]
  before_action :set_form_options, only: %i[create edit new show update]

  def create
    authorize!(@report, to: :manage?)

    return render_preview(:new) if params[:preview]
    return render(:new, status: :unprocessable_content) unless @report.save

    redirect_to(saved_report_location, notice: t('.success', name: @report.name))
  end

  def destroy
    authorize!(@report, to: :manage?)

    @report.destroy!

    redirect_to([:broker, Report], notice: t('.success', name: @report.name))
  end

  def edit
    authorize!(@report, to: :manage?)

    stale?(@report, @today)
  end

  def index
    authorize!(Report, to: :index?)

    @presets = Report::Preset.all
    @reports = Report.includes(:created_by).order(:name)

    stale?(@presets, @reports, User.where(id: @reports.select(:created_by_id)))
  end

  def new
    authorize!(@report, to: :manage?)

    stale?(@duplicate_source, @today)
  end

  def show
    authorize!(@report, to: :view?)

    remember_date_range

    respond_to do |format|
      format.csv { send_report(:csv) }
      format.html do
        @preview = preview_exporter
        stale?(@report, @preview, @today)
      end
      format.yaml { send_report(:yaml) }
    end
  end

  def update
    authorize!(@report, to: :manage?)

    @report.assign_attributes(report_params.except(:record_type))

    return render_preview(:edit) if params[:preview]
    return render(:edit, status: :unprocessable_content) unless @report.save

    redirect_to(saved_report_location, notice: t('.success', name: @report.name))
  end

  private

  def build_report
    @duplicate_source = Report.find_runnable(params[:duplicate]) if params[:duplicate].present?
    @report = Report.new(created_by: current_user)
    @report.assign_attributes(action_name == 'create' ? report_params : new_report_attributes)
    return unless action_name == 'new' && @report.columns.blank? && @report.record_class

    @report.columns = ExportColumns.new(@report.record_class, current_user).default
  end

  def new_report_attributes
    return @duplicate_source.copy_attributes if @duplicate_source

    filters = [params[:q], params[:filters]].select { |query| query.respond_to?(:to_unsafe_h) }.map(&:to_unsafe_h).reduce({}, :merge)

    { columns: (params[:columns] if params[:columns].is_a?(Array)), filters:, record_type: params[:record_type] }
  end

  def preview_exporter = @report.exporter(current_user, from: @from, limit: PREVIEW_LIMIT, to: @to)

  def remember_date_range
    return unless @report.date_range? && allowed_to?(:manage?, @report)
    return unless [@from.iso8601, @to.iso8601] == [params[:from], params[:to]]

    @report.remember_date_range(@from, @to, @today)
  end

  def render_preview(template)
    @preview = preview_exporter if @report.valid?

    render(template, status: @preview ? :ok : :unprocessable_content)
  end

  def report_params
    params.expect(report: [:date_attribute, :name, :record_type, { column_order: [], columns: [], filters: {} }]).with_defaults(filters: {})
  end

  def saved_report_location = [:broker, @report, @report.date_range? ? { from: @from.iso8601, to: @to.iso8601 } : {}]

  def send_report(format)
    exporter = @report.exporter(current_user, from: @from, to: @to)
    send_data(exporter.public_send(:"to_#{format}"), filename: @report.filename(format, from: @from, to: @to)) if stale?(exporter)
  end

  def set_date_range
    @today = ActiveSupport::TimeZone.new(Setting.value!(:time_zone_name)).today
    @from, @to = @report.date_range(@today, from: params[:from], to: params[:to])
  end

  def set_form_options
    return if @report.record_class.blank?

    @date_attributes = @report.date_attributes(current_user)
  end

  def set_report = @report = Report.find_runnable(params[:id])
end
