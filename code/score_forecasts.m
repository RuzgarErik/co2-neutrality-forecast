function scores = score_forecasts(predictions)
% MAE, RMSE and MAPE for every model, country and origin year

miss = predictions.y_pred - predictions.y_true;            % forecast minus actual

predictions.abs_miss = abs(miss);                          % for MAE
predictions.sq_miss  = miss .^ 2;                          % for RMSE
predictions.pct_miss = 100 * abs(miss) ./ abs(predictions.y_true);   % for MAPE

scores = groupsummary(predictions, {'model', 'country', 'origin_year'}, ...
    'mean', {'abs_miss', 'sq_miss', 'pct_miss'});

scores.MAE  = scores.mean_abs_miss;
scores.RMSE = sqrt(scores.mean_sq_miss);
scores.MAPE = scores.mean_pct_miss;

scores = scores(:, {'model', 'country', 'origin_year', 'MAE', 'RMSE', 'MAPE'});
end