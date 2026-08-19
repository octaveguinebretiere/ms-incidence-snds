/* cap input rows for the captured run */
options obs=100;

/* sasdata1 stands in for the sasdata1 library referenced throughout the
   source repo's pipeline; here it is just a second WORK-like library so
   the script's `sasdata1.*` references resolve without an external mount */
libname sasdata1 (work);
