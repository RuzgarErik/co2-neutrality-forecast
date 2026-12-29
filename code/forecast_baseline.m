function predictions = forecast_baseline(panel, method, origin_year, max_horizon, min_co2)
% Flat or drift forecasts from one origin year, for every country in the panel.
%   method = "flat"  : every forecast year equals the origin value
%   method = "drift" : origin value plus the average yearly change of the last 5 years
arguments
    panel table
    method      (1,1) string {mustBeMember(method, ["flat", "drift"])}
    origin_year (1,1) double
    max_horizon (1,1) double = 7
    min_co2     (1,1) double = 1
end

drift_window  = 5;
country_codes = unique(panel.iso_code);
pieces = {};

for k = 1:numel(country_codes)
    code         = country_codes(k);
    country_rows = panel(panel.iso_code == code, :);

    % only countries that are big enough at the origin
    value_at_origin = country_rows.co2(country_rows.year == origin_year);
    if isempty(value_at_origin) || isnan(value_at_origin) || value_at_origin < min_co2
        continue
    end

    % yearly change: 0 for flat, the 5-year average change for drift
    yearly_change = 0;
    if method == "drift"
        value_5y_before = country_rows.co2(country_rows.year == origin_year - drift_window);
        if isempty(value_5y_before) || isnan(value_5y_before)
            continue
        end
        yearly_change = (value_at_origin - value_5y_before) / drift_window;
    end

    % actual values for the years after the origin (NaN if the year does not exist)
    target_years = (origin_year + 1) : (origin_year + max_horizon);
    [year_found, position] = ismember(target_years, country_rows.year);
    actual = nan(max_horizon, 1);
    actual(year_found) = country_rows.co2(position(year_found));

    horizon = (1:max_horizon)';
    one_country = table();
    one_country.model       = repmat(method, max_horizon, 1);
    one_country.country     = repmat(code, max_horizon, 1);
    one_country.origin_year = repmat(origin_year, max_horizon, 1);
    one_country.horizon     = horizon;
    one_country.target_year = target_years';
    one_country.y_true      = actual;
    one_country.y_pred      = value_at_origin + horizon * yearly_change;

    one_country = one_country(~isnan(one_country.y_true), :);   % keep years that have an actual
    pieces{end+1} = one_country;
end

predictions = vertcat(pieces{:});
end