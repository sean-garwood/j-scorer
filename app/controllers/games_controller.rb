class GamesController < ApplicationController
  SAVE_LOGGED_OUT_MESSAGE =
    'Your game was not saved because you are not logged in. ' \
    'Log in to save it.'.freeze
  REDATE_LOGGED_OUT_MESSAGE =
    'The show date was not changed because you are not logged in. ' \
    'Log in to change it.'.freeze
  LOGGED_OUT_MESSAGES = { 'save' => SAVE_LOGGED_OUT_MESSAGE,
                          'redate' => REDATE_LOGGED_OUT_MESSAGE }.freeze

  prepend_before_action :logged_in_user, except: %i[game check]
  # Prepended last, so it also sees requests rejected by the login and CSRF checks.
  prepend_around_action :refund_rejected_save, only: %i[save]
  before_action :parse_show_date, only: %i[save]
  before_action :parse_old_and_new_dates, only: %i[redate]
  before_action :find_game_to_redate, only: %i[redate]
  before_action :find_game_to_destroy, only: %i[destroy]
  before_action :find_or_create_game_to_save, only: %i[save]

  def game
    @game_id = params[:g]
    @existing_game = current_user&.existing_game_id?(@game_id)
  rescue ArgumentError, TypeError
    # TypeError will be thrown if no date is given.
    # ArgumentError will be thrown if date cannot be parsed.
    @game_id = nil
    @existing_game = false
  end

  def destroy
    @game.destroy
    redirect_back_or_to stats_url
  end

  def json
    if (game = current_user.games.find_by(game_id: params[:game_id]))
      render json: game
    else
      render json: {}, status: :not_found
    end
  end

  def save
    if @game.update(game_params)
      render json: { ids: category_ids(@game) }
    else
      render json: @game.errors, status: :conflict
    end
  rescue ActiveRecord::RecordNotFound
    # This will fire if there is a mismatch between the category IDs
    # in the request and those in @game.
    render json: { final_id: ['No match'] }, status: :conflict
  end

  def redate
    @game.show_date = @new_date
    @game.game_id = nil
    @game.save!
    render json: { success: true, newDate: @new_date.strftime('%F') }
  end

  def check
    is_match = (Final.find(params[:final_id]).game.user == current_user) || ''
    render json: { match: is_match }
  rescue ActiveRecord::RecordNotFound
    render json: { match: '' }
  end

  private

  # XHR follows redirects silently, so the Game page would never learn that the
  # user is logged out. Return a 401 with the login path in the Location header
  # instead, and let the client navigate there.
  def logged_in_user
    message = LOGGED_OUT_MESSAGES[action_name]
    return super unless message
    return if logged_in?

    session[:forwarding_url] = game_url
    flash[:danger] = message
    render json: { login: [message] },
           status: :unauthorized, location: login_path
  end

  # A rejected save stores nothing, so it doesn't use up the user's one save per
  # 30 seconds. Server errors still count, as do all requests to the per-IP limit.
  def refund_rejected_save
    yield
    Rack::Attack.refund(request, 'save/user') if response.client_error?
  rescue ActionController::InvalidAuthenticityToken, ActiveRecord::RecordNotFound
    Rack::Attack.refund(request, 'save/user')
    raise
  end

  def category_ids(game)
    game.sixths.reload.map(&:id) + [game.final.id]
  end

  def parse_show_date
    @show_date = Date.parse(params[:game][:show_date])
  rescue ArgumentError
    render json: { date: ['Could not parse show date'] }, status: :bad_request
  end

  def parse_old_and_new_dates
    @old_date = Date.parse(params[:oldDate])
    @new_date = Date.parse(params[:newDate])
  rescue ArgumentError
    render json: { errors: ['bad_date'] }, status: :bad_request
  end

  def find_game_to_redate
    @game = find_game_from_final_id_and_date(params[:finalID], @old_date)
    return render json: { errors: ['no_show'] }, status: :not_found unless @game
  end

  def find_game_to_destroy
    @game = current_user.games.find_by(game_id: params[:game_id])
    redirect_back_or_to root_url if @game.nil?
  end

  def find_or_create_game_to_save
    if (final_id = params[:game][:final_attributes][:id]).blank?
      # Not saved here: #save inserts the game and its categories in one
      # transaction, so a failure leaves no empty game behind.
      @game = current_user.games.build(show_date: @show_date)
    else
      @game = find_game_from_final_id_and_date(final_id, @show_date)
      unless @game
        date = Final.find(final_id)&.game&.show_date
        return render json: { date: ['Invalid change', date] },
                      status: :bad_request
      end
    end
  end

  def find_game_from_final_id_and_date(final_id, show_date)
    final = Final.find_by(id: final_id)
    game = final.game if final
    unless game && game.show_date == show_date && game.user == current_user
      return nil
    end
    game
  end

  # rubocop:disable all
  def game_params
    params.require(:game)
          .permit(:show_date, :date_played, :play_type, :rerun,
                  :round_one_score, :round_two_score, :final_result,
                  { sixths_attributes: [:type, :board_position, :title,
                                        :result1, :result2, :result3, :result4,
                                        :result5, :topics_string, :id] },
                  { final_attributes: [:category_title, :result, :third_right,
                                       :second_right, :first_right,
                                       :topics_string, :id] })
  end
  # rubocop:enable all
end
