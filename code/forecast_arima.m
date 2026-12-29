function predictions = forecast_arima(panel, origin_year)
% ARIMA(1,1,0) on log CO2, one model per country (Econometrics Toolbox)

max_horizon = 7;
empty_model = arima('Constant', 0, 'ARLags', 1, 'D', 1);
codes       = unique(panel.iso_code(panel.year == origin_year & panel.co2 >= 1));
pieces      = {};

for k = 1:numel(codes)
    rows = panel(panel.iso_code == codes(k) & panel.in_window, :);
    past = rows(rows.year <= origin_year, :);

    % only use the years after the last missing value
    last_bad = find(~(past.co2 > 0), 1, 'last');
    if ~isempty(last_bad)
        past = past(last_bad + 1:end, :);
    end
    if height(past) < 15
        continue
    end

    log_co2    = log(past.co2);
    fitted     = estimate(empty_model, log_co2, 'Display', 'off');
    log_future = forecast(fitted, max_horizon, log_co2);

    horizon           = (1:max_horizon)';
    actual            = nan(max_horizon, 1);
    [found, position] = ismember(origin_year + horizon, rows.year);
    actual(found)     = rows.co2(position(found));

    one_country = table();
    one_country.model       = repmat("arima", max_horizon, 1);
    one_country.country     = repmat(codes(k), max_horizon, 1);
    one_country.origin_year = repmat(origin_year, max_horizon, 1);
    one_country.horizon     = horizon;
    one_country.target_year = origin_year + horizon;
    one_country.y_true      = actual;
    one_country.y_pred      = exp(log_future);
    pieces{end+1} = one_country(~isnan(actual), :);
end
predictions = vertcat(pieces{:});
end