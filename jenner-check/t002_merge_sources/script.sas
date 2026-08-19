/* Adapted from CODE/4.MERGE/merge.sas (octaveguinebretiere/ms-incidence-snds)
   Original reads work.extraction_hosp / work.extraction_dmt / work.extraction_ltd,
   the outputs of the repo's extract + filter steps against the real SNDS
   database. This bundle keeps the PROC SQL logic unmodified and supplies
   the three input tables via inline DATALINES instead -- one row per
   simulated MS-related event (hospitalisation, drug claim, long-term-
   disease benefit), matching the real column names (ben_idt_ano,
   exe_soi_dtd). All identifiers/dates are invented for this test. */

data work.extraction_hosp;
    input ben_idt_ano $10. exe_soi_dtd :date9.;
    format exe_soi_dtd date9.;
    datalines;
A000000001 15JAN2015
A000000002 03MAR2017
A000000005 22JUL2019
;
run;

data work.extraction_dmt;
    input ben_idt_ano $10. exe_soi_dtd :date9.;
    format exe_soi_dtd date9.;
    datalines;
A000000001 12JUN2016
A000000003 09FEB2019
A000000006 30SEP2020
;
run;

data work.extraction_ltd;
    input ben_idt_ano $10. exe_soi_dtd :date9.;
    format exe_soi_dtd date9.;
    datalines;
A000000002 01APR2017
A000000004 18NOV2018
;
run;

/* --- unmodified logic from merge.sas --- */

proc sql;

   create table work.extraction_hosp as

      select ben_idt_ano,
             exe_soi_dtd

      from work.extraction_hosp

quit;

proc sql;

   create table work.extraction_dmt as

      select ben_idt_ano,
             exe_soi_dtd

      from work.extraction_dmt

quit;

proc sql;

   create table work.extraction_ltd as

      select ben_idt_ano,
             exe_soi_dtd

      from work.extraction_ltd

quit;

proc sql;
   create table work.extraction_hosp_ltd_dmt as

      select ben_idt_ano,
             exe_soi_dtd,
             'hosp' as source
      from work.extraction_hosp

      union

      select ben_idt_ano,
             exe_soi_dtd,
             'dmt' as source
      from work.extraction_dmt

      union

      select ben_idt_ano,
             exe_soi_dtd,
             'ltd' as source

      from work.extraction_ltd;
quit;

title "extraction_hosp_ltd_dmt (jenner-check mock data)";
proc print data=work.extraction_hosp_ltd_dmt noobs;
run;
title;
