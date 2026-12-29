# Carbon Neutrality: Forecasting CO₂ Emissions by Country

[MathWorks Challenge Project 242](https://github.com/mathworks/MATLAB-Simulink-Challenge-Project-Hub/tree/main/projects/Carbon%20Neutrality)

MYZ 307E, Team 4, Faculty of Electrical and Electronics Engineering, Istanbul Technical University: Rüzgar Erik, İbrahim Ethem Eryaşar, Emre Bahçeci

Course instructor: Assoc. Prof. Dr. Duygu Bayram Kara

![CO2 emissions by country over time](results/co2_movie.gif)

## About

We forecast CO₂ emissions from fossil fuels and industry for 168 countries up to 2032. Our final
model is one ridge regression trained on all countries together, with each country measured on
its own scale. We then compare each forecast with the path needed to reach a 2050 target
(by default, at most 20% of the country's highest year).

The full story is in our [report](Report.pdf).

## Requirements

- MATLAB R2025a or later
- Statistics and Machine Learning Toolbox
- Econometrics Toolbox

## How to run

1. Open this folder in MATLAB as the Current Folder.
2. Run `CarbonNeutrality.m`. It takes about 5-10 minutes.
3. The dashboard opens automatically near the end.

## Results

Test: forecasts made from 2018 for 2019–2025, on 151 countries.

| Model | Typical (median) error |
| --- | --- |
| **Ridge v2 (ours)** | **9.93%** |
| Ridge v1 | 10.57% |
| Boosted trees | 11.15% |
| Random forest | 11.23% |
| Drift (recent trend) | 11.43% |
| Flat (no change) | 11.45% |
| ARIMA(1,1,0) | 11.51% |

Against the reference models of Zhang and Dong (2023):

- Ridge v2 has a lower error than TVP-VAR in China, the UK and the USA, but not in Japan.
- For the USA one year ahead, it beats the LSTM, but "same as last year" is still slightly better.

### Test on 2019–2025

![All models on 151 countries](results/compare_151_countries.png)

The four-country test below compares the random forest with the simple guesses.

![Test for the USA, UK, Japan and China](results/exam_four_countries.png)

### Against the reference models and ARIMA

![Error compared with TVP-VAR](results/compare_tvpvar.png)

![Comparison with the LSTM](results/compare_lstm.png)

![ARIMA and ridge v2](results/arima_vs_v2.png)

### Is it only luck?

![Error for each starting year](results/every_year.png)

![Sign test](results/sign_test.png)

![Countries where ridge v2 or the recent trend is closer](results/map_v2_vs_drift.png)

### Forecast bands and tree settings

The forecast bands below are from ridge v1, our earlier model.

![Ridge forecasts with 90% bands](results/ridge_bands.png)

![Random forest settings](results/tuning_bagged.png)

![Boosted tree settings](results/tuning_boosted.png)

## Path to 2050

With the 20% rule, 108 of 168 countries are off track, and the gap in 2032 is 14.1 billion tonnes.

![The 20 biggest emitters, 2025 to 2032](results/top20_2032.png)

The four-country plot below uses the 2050 targets of Zhang and Dong (2023).

![Needed path and forecast](results/path_2050.png)

![Results for different 2050 targets](results/neutrality_shares.png)

## Dashboard

### World view of the neutrality gap

![World view of the neutrality gap](dashboardimages/dashboard_neutrality_world.png)

### Turkey

![Turkey](dashboardimages/dashboard_turkey.png)

### China

![China](dashboardimages/dashboard_china.png)

### Germany

![Germany](dashboardimages/dashboard_germany.png)

### Regions

![Regions](dashboardimages/dashboard_regions.png)

### World map

![World map](dashboardimages/dashboard_world_map.png)

### Country ranking

![Country ranking](dashboardimages/dashboard_ranking.png)

### Model errors

![Model errors](dashboardimages/dashboard_models.png)

## Folders

- `CarbonNeutrality.m`: main script
- `code/`: functions and the dashboard
- `dataset/`: input data
- `results/`: tables and figures
- `dashboardimages/`: dashboard screenshots
- `out/`: data coverage table and figures

## Data

CO₂, GDP and population data: [Our World in Data](https://ourworldindata.org/co2-and-greenhouse-gas-emissions)
(CC BY 4.0). Its CO₂ numbers come from the Global Carbon Budget.

## Reference work

Zhang, H. and Dong, Y. (2023). The path to carbon neutrality: a time series approach.
[doi:10.1117/12.2676311](https://doi.org/10.1117/12.2676311)

## Use of generative AI

Claude (Anthropic) was used throughout this project, including drafting this README. The team studied and verified the results.

## License

[MIT](LICENSE)
