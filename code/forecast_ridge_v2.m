function predictions = forecast_ridge_v2(panel, origin_year, card_years)
% Ridge regression, one straight-line model per horizon.
% It learns growth compared to how jumpy each country is.


% 2) under lambda
if nargin < 3
    card_years = origin_year;
end

max_horizon = 7;
lambda      = 1000;        % bigger = weights pulled closer to zero
% 
% % OLD feature_names = {'feat_co2_growth', 'feat_co2_growth_lag1', ...
%     'feat_co2_growth_lag2', 'feat_co2_growth_lag3', ...
%     'feat_co2_growth_avg5', 'feat_pop_growth', ...
%     'feat_gdp_pc_growth', 'feat_log_intensity', ...
%     'feat_log_co2_pc', 'feat_steadiness', ...
%     'feat_volatility', 'feat_co2_growth_avg10'};

feature_names = {'feat_co2_growth', 'feat_co2_growth_lag1', ...
        'feat_co2_growth_lag2', 'feat_co2_growth_lag3', ...
        'feat_co2_growth_avg5', 'feat_pop_growth', ...
        'feat_log_co2_pc', 'feat_steadiness', ...
        'feat_volatility', 'feat_co2_growth_avg10'};


% ridge can't handle gaps, so drop cards with a missing feature
%cards       = panel(panel.in_window & panel.co2 >= 1 & panel.has_gdp_pop, :);
cards = panel(panel.in_window & panel.co2 >= 1, :); % no more gdp

has_missing = any(isnan(cards{:, feature_names}), 2);
cards       = cards(~has_missing, :);

features  = cards{:, feature_names};
jumpiness = cards.feat_volatility + 0.01;    % 0.01 avoids dividing by zero
is_test = ismember(cards.year, card_years);
n_test    = sum(is_test);
pieces    = cell(1, max_horizon);

for horizon = 1:max_horizon
    target_name = sprintf('target_growth_h%d', horizon);
    target      = cards.(target_name);

    % training cards: the answer was already known at the origin
    is_train = (cards.year + horizon <= origin_year) & ~isnan(target);

    %outliers and underliers 

    % limits come from the training cards only, so there's no leak
    low_limit  = quantile(features(is_train, :), 0.01);
    high_limit = quantile(features(is_train, :), 0.99);

    % pull extreme values back to the limits
    clean_features = max(features, low_limit);
    clean_features = min(clean_features, high_limit);

    %outliers and underliers 

    % learn: weights(1) is the constant, the rest is one weight per feature
    scaled_target = target ./ jumpiness;
    weights = ridge(scaled_target(is_train), clean_features(is_train, :), lambda, 0);

    scaled_growth = weights(1) + clean_features(is_test, :) * weights(2:end);
    predicted_growth = scaled_growth .* jumpiness(is_test);

    one_horizon = table();
    one_horizon.model       = repmat("ridge_v2", n_test, 1);
    one_horizon.country     = cards.iso_code(is_test);
    one_horizon.origin_year = cards.year(is_test);
    one_horizon.horizon     = repmat(horizon, n_test, 1);
    one_horizon.target_year = one_horizon.origin_year + horizon;
    one_horizon.y_true      = cards.co2(is_test) .* exp(target(is_test));
    one_horizon.y_pred      = cards.co2(is_test) .* exp(predicted_growth);

    %has_answer      = ~isnan(one_horizon.y_true);
    has_answer = ~isnan(one_horizon.y_true) | one_horizon.target_year > max(panel.year);
    pieces{horizon} = one_horizon(has_answer, :);
end

predictions = vertcat(pieces{:});
end