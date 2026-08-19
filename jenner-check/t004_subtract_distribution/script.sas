/* Adapted from CODE/6.SUBTRACT/subtract.sas (octaveguinebretiere/ms-incidence-snds)
   Original %DISTRIBUTION_INDEX macro summarizes the number of incident MS
   cases per year and plots it with PROC SGPLOT, applied to the real
   ms_sensitive case table built from SNDS data. This bundle keeps the
   macro unmodified and supplies a small mock case table (one row per
   patient with their index date) via inline DATALINES, spanning a few
   years, so the year-count summary and scatter plot run against invented
   data. All identifiers/dates are invented for this test. */

data work.test;
    length ben_idt_ano $10;
    input ben_idt_ano exe_soi_dtd :date9.;
    format exe_soi_dtd datetime20.;
    exe_soi_dtd = dhms(exe_soi_dtd, 0, 0, 0);
    datalines;
A000000001 15JAN2018
A000000002 03MAR2018
A000000003 09FEB2019
A000000004 22JUL2019
A000000005 30SEP2019
A000000006 12JUN2020
A000000007 18NOV2020
;
run;

/* --- unmodified macro logic from subtract.sas --- */

%macro DISTRIBUTION_INDEX(TABLE=, YEAR_MIN=, YEAR_MAX=, Y_MIN = , Y_MAX =);

proc sql;
    create table distribution_par_annee as
    select year(datepart(exe_soi_dtd)) as annee,
           count(*) as nombre_obs
    from work.&TABLE
    group by year(datepart(exe_soi_dtd))
    order by annee;
quit;

	proc sort data=work.distribution_par_annee out=work.distribution_par_annee nodupkey;
    by annee;
	run;

;

/* Création du graphique */

proc sgplot data=work.DISTRIBUTION_PAR_ANNEE;
    scatter x=annee y=nombre_obs / markerattrs=(symbol=circlefilled);
    xaxis label="Annees" values=(&YEAR_MIN to &YEAR_MAX by 1);
    yaxis label="Nombre de cas incidents" values=(&Y_MIN to &Y_MAX by 100);
run;
	/*** Fin de la boucle ***/
%mend DISTRIBUTION_INDEX;

%DISTRIBUTION_INDEX(TABLE=test,
					YEAR_MIN = 2018,
					YEAR_MAX = 2020,
					Y_MIN = 0,
					Y_MAX = 10);

title "distribution_par_annee (jenner-check mock data)";
proc print data=work.distribution_par_annee noobs;
run;
title;
