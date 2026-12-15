class BackupsController < ApplicationController
  include BackupsHelper

  before_action :dump_anonymous_user

  def new
    user = current_user
    job = CreateBackupJob.perform_later(user)
    render json: { status: 'new', job_id: job.job_id, games: user.games.count }
  end

  def status
    # TODO: check owner
    head :not_found and return unless job_id?(params[:backup_id])

    # TODO: SolidCache
    job_status = ActiveJob::Status.get(params[:backup_id])
    logger.info { "About to return backup job status: #{job_status}" }
    render json: job_status
  end

  def download
    path = CreateBackupJob.path_for(current_user, params[:backup_id])
    head :not_found and return unless path && File.file?(path)

    timestamp = Time.zone.now.strftime('%Y%m%d%H%M%S')
    send_file path,
              filename: "backup#{timestamp}.jscor",
              type: 'application/octet-stream'
  end

  def restore
    games = parse_file(params[:backup_file])
    render 'failed_restore' and return unless games.present?

    job = RestoreFromBackupJob.perform_later(current_user, games)
    @games_count = games.count
    @job_id = job.job_id
  end

  def restore_progress
    # TODO: check owner
    head :not_found and return unless job_id?(params[:restore_id])

    # TODO: SolidCache
    job_status = ActiveJob::Status.get(params[:restore_id])
    logger.info { "About to return restore job status: #{job_status}" }
    render json: job_status
  end

  private

  def job_id?(id)
    id.is_a?(String) && CreateBackupJob::JOB_ID_FORMAT.match?(id)
  end
end
