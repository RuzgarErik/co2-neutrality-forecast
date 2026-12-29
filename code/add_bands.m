function forecasts = add_bands(forecasts, practice, panel)
% 90% bands: narrow for calm countries, wide for jumpy ones

practice_scale = sqrt(find_jumpiness(practice, panel));
forecast_scale = sqrt(find_jumpiness(forecasts, panel));

% how far off we were in practice, in "jumpiness units"
scaled_miss = log(practice.y_true ./ practice.y_pred) ./ practice_scale;

forecasts.lower = zeros(height(forecasts), 1);
forecasts.upper = zeros(height(forecasts), 1);

for horizon = 1:7
    limits = quantile(scaled_miss(practice.horizon == horizon), [0.05, 0.95]);
    is_row = forecasts.horizon == horizon;
    forecasts.lower(is_row) = forecasts.y_pred(is_row) .* exp(limits(1) * forecast_scale(is_row));
    forecasts.upper(is_row) = forecasts.y_pred(is_row) .* exp(limits(2) * forecast_scale(is_row));
end
end

function jumpiness = find_jumpiness(rows, panel)
% look up each country's volatility in the year we forecast from
row_keys      = rows.country + "_" + string(rows.origin_year);
panel_keys    = panel.iso_code + "_" + string(panel.year);
[~, position] = ismember(row_keys, panel_keys);
jumpiness     = panel.feat_volatility(position) + 0.01;
end