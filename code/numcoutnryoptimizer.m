%% Sensitivity of the year window to minCountries
T   = readtable("dataset/owid_co2.csv");
iso = string(T.iso_code);
table_countries = T(~(ismissing(iso) | iso == ""), :);
isoC = string(table_countries.iso_code);

valid_mat = ~ismissing(table_countries(:, {'gdp','population','co2'}));
all_ok    = all(valid_mat, 2);                                   % row level: all three present
[G, yr]   = findgroups(table_countries.year);
all_cols_complete = splitapply(@sum, double(all_ok), G);         % complete countries per year

thrs = 20:10:160;
res  = nan(numel(thrs), 6);                                      % cols: thr y0 y1 nYears countryYears countries
for i = 1:numel(thrs)
    ok = all_cols_complete >= thrs(i);
    if ~any(ok)
        res(i,:) = [thrs(i) nan nan 0 0 0];
        continue
    end
    y0 = min(yr(ok));  y1 = max(yr(ok));
    inWin = all_ok & table_countries.year >= y0 & table_countries.year <= y1;
    res(i,:) = [thrs(i) y0 y1 y1-y0+1 sum(inWin) numel(unique(isoC(inWin)))];
end
res = array2table(res, 'VariableNames', ...
    {'minCountries','y0','y1','nYears','countryYears','countries'});
disp(res)

%% Plot
f = figure('Position',[100 100 1000 400]);
tiledlayout(1,2);
nexttile
plot(res.minCountries, res.y0, '-o', res.minCountries, res.y1, '-s', 'LineWidth', 1.3)
legend({'first year','last year'}, 'Location','best')
xlabel('minCountries'); ylabel('Year'); title('Year window vs threshold')
nexttile
plot(res.minCountries, res.countryYears, '-o', 'LineWidth', 1.3)
xlabel('minCountries'); ylabel('Complete country-years'); title('Data kept vs threshold')
exportgraphics(f, 'results/mincountries_sensitivity.png', 'Resolution', 300);

%we have picked 120