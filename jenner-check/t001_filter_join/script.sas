/* Adapted from CODE/3.FILTER/filter.sas (octaveguinebretiere/ms-incidence-snds)
   Original macros %to_work and %inner_join_ read from the sasdata1 library,
   which in the source repo is populated from Oracle views over the French
   SNDS national health-claims database (oravue.*) and is not available
   outside that secure environment.

   This bundle keeps the macro logic byte-for-byte and swaps the source
   library for a small in-memory mock built from DATALINES: a beneficiary
   table (ben_tot) and an MS drug-claim extraction table (ms_atc_06_23),
   using the same key columns (ben_nir_psa, ben_idt_ano, exe_soi_dtd) the
   real pipeline joins on. All patient identifiers and dates below are
   invented for this test and do not correspond to any real SNDS record. */

/* mock beneficiary table, standing in for work.ben_tot after clean.sas.
   LENGTH is declared explicitly ahead of INPUT so each fixed-width
   character field is captured in full via token-delimited list input. */
data work.ben_tot;
    length ben_nir_psa $12 ben_idt_ano $10;
    input ben_nir_psa ben_idt_ano ben_sex_cod;
    datalines;
100000000001 A000000001 1
100000000002 A000000002 2
100000000003 A000000003 1
100000000004 A000000004 2
100000000005 A000000005 1
100000000006 A000000006 2
;
run;

/* mock DMT (disease-modifying therapy) claim extraction, standing in for
   sasdata1.ms_atc_06_23 -- one row per reimbursement claim */
data sasdata1.ms_atc_06_23;
    length ben_nir_psa $12 pha_atc_cla $8;
    input ben_nir_psa exe_soi_dtd :date9. pha_atc_cla;
    format exe_soi_dtd date9.;
    datalines;
100000000001 15JAN2015 L04AA23
100000000001 12JUN2016 L04AA23
100000000002 03MAR2017 L04AA27
100000000004 21NOV2018 L04AA31
100000000007 09FEB2019 L04AA23
;
run;

/* --- unmodified macro logic from filter.sas --- */

%macro to_work(TABLEIN=, TABLEOUT=);

        proc sql;
        create table work.&TABLEOUT as
        select *
        from sasdata1.&TABLEIN;
        quit;

                ;
    /*** Fin de la boucle ***/
%mend to_work;

%to_work(tablein=ms_atc_06_23, tableout=ms_atc_06_23);

proc sql;
        create table work.ms_atc_06_23 as
        select a.*, b.ben_idt_ano
        from work.ms_atc_06_23 a left join work.ben_tot b
on a.ben_nir_psa = b.ben_nir_psa;
        quit;

%macro inner_join_(table_out=,table_one=, table_two=);

    proc sql;
    create table work.&table_out as
    select a.*, b.ben_idt_ano
    from work.&table_one a inner join work.&table_two b
    on a.ben_nir_psa = b.ben_nir_psa

;
%mend inner_join_;

%inner_join_(table_out = ms_atc_06_23,
            table_one = ms_atc_06_23,
            table_two = ben_tot);

proc sort data=work.ms_atc_06_23 out=work.ms_atc_06_23 nodupkey;
by ben_idt_ano exe_soi_dtd;
run;

title "extraction_dmt after to_work + inner_join_ (jenner-check mock data)";
proc print data=work.ms_atc_06_23 noobs;
run;
title;
