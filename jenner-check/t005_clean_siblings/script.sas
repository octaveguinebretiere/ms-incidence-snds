/* Adapted from CODE/1.CLEAN/clean.sas (octaveguinebretiere/ms-incidence-snds)
   Original %clean_ben_idt macro excludes same-sex "sibling" identifier
   collisions (a known SNDS quirk: the pseudonymized identifier cannot
   distinguish same-sex siblings in the hospital data) and beneficiaries
   from social security schemes only added to the database in 2012 (whose
   inclusion would create spurious prevalent cases). It reads from
   oravue.ir_ben_r / oravue.ir_ben_r_arc and oraval.IR_ORG_V, Oracle views
   over the real SNDS beneficiary registry. This bundle keeps the macro
   unmodified and supplies a small mock beneficiary table via inline
   DATALINES, including one genuine same-sex-sibling collision (two
   distinct ben_idt_ano sharing one ben_nir_psa/ben_rng_gem pair with no
   regime change) and one excluded-regime beneficiary, so the macro's
   exclusion logic runs against invented data. All identifiers are
   invented for this test. */

/* ben_dte_ins is built as a genuine SAS datetime value (seconds since
   1960-01-01), matching how the real SNDS ir_ben_r view stores it -- the
   macro's own regime-window filter compares it against DATETIME literals
   ("...:0:0:0"dt), which requires a datetime, not a plain date, on the
   left-hand side. */
data work.ben_tot;
    length ben_nir_psa $13 ben_idt_ano $10 org_aff_ben $9 rgm_grg_cod $2;
    input ben_nir_psa ben_rng_gem ben_idt_ano ben_cdi_nir $ org_aff_ben ben_dte_ins_date :date9.;
    rgm_grg_cod = substr(org_aff_ben, 1, 2);
    ben_dte_ins = dhms(ben_dte_ins_date, 0, 0, 0);
    format ben_dte_ins datetime20.;
    drop ben_dte_ins_date;
    datalines;
1800000000001 1 A000000001 00 010000001 15JAN2005
1800000000001 2 A000000002 00 010000001 15JAN2005
2800000000003 1 A000000003 00 040000001 15JUN2010
3800000000004 1 A000000004 00 010000002 22JUL2019
;
run;

/* --- unmodified macro logic from clean.sas --- */

%macro clean_ben_idt_idt(tablein= ,tableout=);

	%let regimes = ('04', '05', '06', '07');

	%let soi_dtd_filter= %sysfunc(inputn(01012006,DDMMYY8),date9);
	%let soi_dtf_filter= %sysfunc(inputn(01012013,DDMMYY8),date9);


	proc sql;

		create table work.excl_reg as
		select ben_idt_ano
		from work.&tablein
		where rgm_grg_cod in &regimes
		and ben_dte_ins between "&soi_dtd_filter:0:0:0"dt and "&soi_dtf_filter:0:0:0"dt;

	proc sql;

		create table work.&tableout as
		select *
		from work.&tablein a
		left join work.excl_reg b
		on a.ben_idt_ano = b.ben_idt_ano
		where b.ben_idt_ano is null;

	quit;

	proc sql;

	create table work.case_siblings as
	select *
	from work.&tableout
	group by ben_nir_psa having count(distinct ben_rng_gem)>1;

	quit;

	proc sort data=work.case_siblings out=work.case_siblings_sorted nodupkey;
		by ben_idt_ano;
	run;

	proc sort data=work.&tableout out=work.case_real_siblings nodupkey;
	by ben_idt_ano;
	where 0;
	run;

	proc sql;

		create table work.&tableout as
		select *
		from work.&tableout a
		left join work.case_siblings_sorted b
		on a.ben_idt_ano = b.ben_idt_ano
		where b.ben_idt_ano is null;

	quit;

	proc sort data=work.&tableout out=work.&tableout nodupkey;
		by ben_idt_ano;
	run;


%mend clean_ben_idt_idt;

%clean_ben_idt_idt(tablein = ben_tot, tableout = ben_clean);

title "ben_clean after sibling + regime exclusion (jenner-check mock data)";
proc print data=work.ben_clean noobs;
    var ben_nir_psa ben_rng_gem ben_idt_ano rgm_grg_cod;
run;
title;
