/* Caller for the CDC DMI LIBRARY CREATION macro.
   Source: Drug-and-Substance/Drug-Mentions-With-Involvement/Programs/LIBRARY CREATION - MASTER.sas
   The %library_creation macro writes a LIBRARIES.sas program from the supplied folder paths,
   using a DATA _NULL_ step that PUTs LIBNAME statements built with %sysfunc(compress(...)).
   Here we drive it with sample relative paths and read the generated program back to show output. */

%let projectpath = ./;

%macro library_creation(raw_folderpath,
                        input_folderpath,
                        data_folderpath,
                        results_folderpath,
                        temp_folderpath,
                        log_folderpath,
                        autoexec_folderpath
                        );

    %let projectpath = %sysfunc(compress(&projectpath))     ;
    %let raw_folderpath     = %sysfunc(compress(&raw_folderpath))           ;

    filename LIBRARY "&projectpath.LIBRARIES.sas";

    data _null_;
        file LIBRARY;
        put "options dlcreatedir;";
        put "libname raw        %sysfunc(compress('&raw_folderpath'));"     ;
        put "libname input      %sysfunc(compress('&input_folderpath'));"   ;
        put "libname data       %sysfunc(compress('&data_folderpath'));"    ;
        put "libname results    %sysfunc(compress('&results_folderpath'));" ;
        put "libname temp       %sysfunc(compress('&temp_folderpath'));"    ;
        put "libname log        %sysfunc(compress('&log_folderpath'));"     ;
        put "libname autoexec   %sysfunc(compress('&autoexec_folderpath'));";
    run;
    quit;
%mend;

%library_creation(./raw/,
                  ./input/,
                  ./data/,
                  ./results/,
                  ./temp/,
                  ./log/,
                  ./autoexec/);

/* Read the generated LIBRARIES.sas back in and print it to confirm the codegen worked. */
data generated_libraries;
    infile "&projectpath.LIBRARIES.sas" length=linelen;
    input line $varying200. linelen;
run;

proc print data=generated_libraries noobs;
    var line;
run;
