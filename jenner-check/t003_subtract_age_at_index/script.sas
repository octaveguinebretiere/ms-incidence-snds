/* Adapted from CODE/6.SUBTRACT/subtract.sas (octaveguinebretiere/ms-incidence-snds)
   Original %age_at_index macro joins a case table against the cleaned
   beneficiary table (work.ben_tot, built from the real SNDS beneficiary
   views) to add birth year/month and sex, then computes age at the index
   date via dhms()/datepart()/intck(). This bundle keeps the macro
   unmodified and supplies a small mock case table (ms_sensitive, one row
   per patient with their index date) and a mock beneficiary table
   (ben_tot, birth year/month + sex code) via inline DATALINES. All
   identifiers/dates are invented for this test. */

/* exe_soi_dtd is built as a genuine SAS datetime value (seconds since
   1960-01-01), matching how PMSI/DCIR care-date fields are stored in the
   real SNDS -- the macro's own datepart(b.exe_soi_dtd) call requires a
   datetime, not a plain date, as its input. */
data work.ms_sensitive;
    length ben_idt_ano $10;
    input ben_idt_ano :$10. exe_soi_dtd_date :date9.;
    exe_soi_dtd = dhms(exe_soi_dtd_date, 0, 0, 0);
    format exe_soi_dtd datetime20.;
    drop exe_soi_dtd_date;
    datalines;
A000000001 15JAN2015
A000000002 03MAR2017
A000000003 09FEB2019
;
run;

/* ben_nai_ann kept character (as French claims birth-year codes typically
   are) so the macro's own `ben_nai_moi || '/' || '01' || '/' || ben_nai_ann`
   concatenation produces a clean MM/DD/YYYY string -- a numeric ben_nai_ann
   would implicit-convert via the default BEST12. format and pad with
   leading blanks that push the year past the informat's column window. */
data work.ben_tot;
    length ben_idt_ano $10 ben_nai_ann $4 ben_nai_moi $2;
    input ben_idt_ano :$10. ben_nai_ann :$4. ben_nai_moi :$2. ben_sex_cod;
    datalines;
A000000001 1980 04 1
A000000002 1975 11 2
A000000003 1990 99 1
;
run;

/* --- unmodified macro logic from subtract.sas --- */

%macro age_at_index(TABLE=);

/* on ajoute a chaque ben_idt_ano tous les ben_nir_psa possibles dans ir_ben_r */

proc sql;
	create table work.&TABLE as
	select a.ben_idt_ano,
					a.exe_soi_dtd,
					b.ben_nai_ann,
					b.ben_nai_moi,
					b.ben_sex_cod-1 as sex

	from work.&TABLE a
		 left join work.ben_tot b on a.ben_idt_ano = b.ben_idt_ano

		 ;
	quit;


	proc sql;
    update work.&TABLE
    set BEN_NAI_MOI = '06'
    where BEN_NAI_MOI not in ('01','02','03','04','05','06','07','08','09','10','11','12');
	quit;


	proc sql;
		create table work.&TABLE as

		select *,
				dhms(input(b.ben_nai_moi || '/' || '01' || '/' || b.ben_nai_ann, mmddyy10.),0,0,0) format = datetime20. as DAT_NAI_SAS

		from work.&TABLE b
		;
	quit;
	/* on calcule l age a la prescription : difference entre exe_soi_dtd et la date de naissance */

	proc sql;
		create table work.&TABLE as

		select *,
				intck('day', datepart(b.dat_nai_sas), datepart(b.exe_soi_dtd))/365.25 as age_at_index

		from work.&TABLE b
		;
	quit;

	proc sort data=&TABLE out=&TABLE nodupkey;
	by ben_idt_ano;
	run;
				;
	/*** Fin de la boucle ***/
%mend age_at_index;


%age_at_index(TABLE=ms_sensitive);

title "ms_sensitive with age_at_index computed (jenner-check mock data)";
proc print data=work.ms_sensitive noobs;
    var ben_idt_ano ben_nai_ann ben_nai_moi sex age_at_index;
run;
title;
