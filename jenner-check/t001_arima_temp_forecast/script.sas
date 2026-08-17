title;
/* Bundle note: original script reads august_train_clean.csv /
   september_valid_clean.csv via INFILE from a hardcoded C:\ path.
   Inlined here as DATALINES (same column layout: Date, Time,
   Temperature, Obs) so the bundle is self-contained. */
data august_train_clean;
	input Date :mmddyy10. Time :3. Temperature :3. Obs :2.;
	format Date mmddyy10.;
	datalines;
08/01/2020 0 62.3 1
08/01/2020 1 61.3 2
08/01/2020 2 62.6 3
08/01/2020 3 63.8 4
08/01/2020 4 66.5 5
08/01/2020 5 68.3 6
08/01/2020 6 70.8 7
08/01/2020 7 71.2 8
08/01/2020 8 73.8 9
08/01/2020 9 74.7 10
08/01/2020 10 76.4 11
08/01/2020 11 77.7 12
08/01/2020 12 77.1 13
08/01/2020 13 77.1 14
08/01/2020 14 77.2 15
08/01/2020 15 75.7 16
08/01/2020 16 73.4 17
08/01/2020 17 72.2 18
08/01/2020 18 70.6 19
08/01/2020 19 66.9 20
08/01/2020 20 66.6 21
08/01/2020 21 64.7 22
08/01/2020 22 62.8 23
08/01/2020 23 61.6 24
08/02/2020 0 62.9 1
08/02/2020 1 61.9 2
08/02/2020 2 62.3 3
08/02/2020 3 63.5 4
08/02/2020 4 66.7 5
08/02/2020 5 68.1 6
08/02/2020 6 70.6 7
08/02/2020 7 72.5 8
08/02/2020 8 74.1 9
08/02/2020 9 76.6 10
08/02/2020 10 76.7 11
08/02/2020 11 77.8 12
08/02/2020 12 78.7 13
08/02/2020 13 78.0 14
08/02/2020 14 77.7 15
08/02/2020 15 75.8 16
08/02/2020 16 74.4 17
08/02/2020 17 71.2 18
08/02/2020 18 69.5 19
08/02/2020 19 67.5 20
08/02/2020 20 65.2 21
08/02/2020 21 63.8 22
08/02/2020 22 62.3 23
08/02/2020 23 61.8 24
08/03/2020 0 62.3 1
08/03/2020 1 62.0 2
08/03/2020 2 62.8 3
08/03/2020 3 63.8 4
08/03/2020 4 65.5 5
08/03/2020 5 68.8 6
08/03/2020 6 70.3 7
08/03/2020 7 72.3 8
08/03/2020 8 73.3 9
08/03/2020 9 76.1 10
08/03/2020 10 76.3 11
08/03/2020 11 77.5 12
08/03/2020 12 79.0 13
08/03/2020 13 78.0 14
08/03/2020 14 77.0 15
08/03/2020 15 76.0 16
08/03/2020 16 74.7 17
08/03/2020 17 72.6 18
08/03/2020 18 69.5 19
08/03/2020 19 67.0 20
08/03/2020 20 65.6 21
08/03/2020 21 63.9 22
08/03/2020 22 62.5 23
08/03/2020 23 63.2 24
;
run;
data september_valid_clean;
	input Date :mmddyy10. Time :3. Temperature :3.;
	format Date mmddyy10.;
	datalines;
09/01/2020 0 59.1
09/01/2020 1 60.7
09/01/2020 2 60.4
09/01/2020 3 62.3
09/01/2020 4 64.3
09/01/2020 5 66.5
09/01/2020 6 67.9
09/01/2020 7 70.1
09/01/2020 8 71.0
09/01/2020 9 73.5
09/01/2020 10 74.7
09/01/2020 11 76.4
09/01/2020 12 76.1
09/01/2020 13 76.2
09/01/2020 14 74.8
09/01/2020 15 73.0
09/01/2020 16 72.7
09/01/2020 17 70.7
09/01/2020 18 67.8
09/01/2020 19 65.1
09/01/2020 20 64.0
09/01/2020 21 62.3
09/01/2020 22 61.6
09/01/2020 23 60.5
;
run;
/* Checking cleanliness of data - there are 24 observations per day */
proc freq data=august_train_clean;
	tables date;
run;
/* Bundle note: the original script's "automatic model selection for a
   baseline" step (an exploratory minic/scan/esacf grid search over
   P=(0:24) Q=(0:24)) and its separate "deterministic difference" ARIMA
   variant (crosscorr=obs, input=obs) are both dropped from this bundle.
   Neither feeds the final forecast/MAPE evaluation below, and together
   they push this script past the hosted engine's 30s anonymous-tier
   time budget. The seasonal-difference variant kept below is the one
   whose forecast actually flows through to the MAPE/MAE step. */
/* Removing stochastic difference of 24 for season and forecasting 1 day */
/* Bundle note: original ODS OUTPUT ResidualWNPlot= capture removed —
   it's populated only when a PLOTS=RESIDUAL/ALL request is in effect,
   and this bundle's PROC ARIMA options were trimmed (see note above),
   so the table is never produced here and the line would just warn. */
proc arima data=august_train_clean;
	identify var=Temperature(24) stationarity=(adf=6);
	estimate p=1 q=(1 24) method=ml;
	forecast lead=24 out=tempforecast;
run;
quit;
/* Removing training observations so that only forecasted values remain */
/* Bundle note: cutoff scaled from 744 (31 days x 24h) to 72 (3 days x 24h)
   to match this bundle's smaller sample; same "keep only the forecast
   horizon" logic as the original script. */
data forecast (keep=forecast);
	set tempforecast;
	if _n_ <= 72 then delete;
run;
/* Calculating MAPE and MAE */
data temp_MAPE;
merge forecast september_valid_clean (rename=(temperature=actual));
	AE = abs(actual - forecast);
	APE = (abs(actual - forecast) / actual)*100;
run;
proc means data=temp_MAPE mean;
	var AE APE;
run;
title;
