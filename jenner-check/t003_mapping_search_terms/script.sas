/* CDC DMI search-term mapping core.
   Source: Drug-and-Substance/Drug-Mentions-With-Involvement/Programs/MAPPING SEARCH TERMS - MINION.sas (Sections 2-3)
   The minion reads a search-term list into macro-variable arrays with PROC SQL "into :", then for each cleaned
   literal text field scans every position for each search term, applying word-boundary tests (leading/trailing
   space, plural "S ") and emitting one row per matched mention with its beginning/ending character positions.
   We substitute small sample search-term and cleaned-record datasets for the CSP libraries; the SQL array load
   and the position-scanning DATA step are reproduced exactly from the repo (one text field shown for clarity). */

/* Sample stand-in for input.&input_search_term_dataset */
data search_terms;
    length search_term $40;
    infile datalines truncover;
    input search_term $char40.;
    datalines;
FENTANYL
HEROIN
COCAINE
OXYCODONE
;
run;

/* Sample stand-in for &INPUT_DATASET_FOLDER..&INPUT_DATASET_FILE._&year */
data cleaned_records;
    length uniq_id 8 cleaned_CHAIN $120;
    infile datalines dsd dlm='|' truncover;
    input uniq_id cleaned_CHAIN $char120.;
    datalines;
1|ACUTE FENTANYL TOXICITY HEROIN USE DISORDER 
2|COCAINE ALCOHOL OXYCODONE ETHANOL 
3|FENTANYLS HEROIN MIXTURE 
;
run;

%let year = 2019;
%let part = 1;
%let firstobs = 1;
%let obs = max;

/* Count of terms and longest term length (set by the harness in production). */
data _term_meta;
    set search_terms end=last;
    retain n 0 maxlen 0;
    n = n + 1;
    maxlen = max(maxlen, lengthn(strip(search_term)));
    if last then output;
    keep n maxlen;
run;
proc sql noprint;
    select n, maxlen
        into :count_search_term, :length_search_term
        from _term_meta;
quit;
%let count_search_term  = %sysfunc(strip(&count_search_term));
%let length_search_term = %sysfunc(strip(&length_search_term));

%macro MAPPING_SEARCH_TERMS_MINION();

    %let length_search_term = %eval(&length_search_term + 1);
    %put count_search_term  = &count_search_term;
    %put length_search_term = &length_search_term;

    proc sql noprint;
        select strip(upcase(search_term))
            into :search_term_1          - :search_term_%sysfunc(strip(&count_search_term))
            from search_terms;
    quit;
    /* The minion also loads a per-term word count into a :countw_search_term_* array; that
       array is not referenced by the position-scanning step below, so it is omitted here to
       keep this self-contained sample focused on the term-mapping algorithm itself. */

    data mentions (compress = yes);
        length  search_term     $&length_search_term..
                text_field      $32.
                ;
        set cleaned_records;
        %let text_field = cleaned_CHAIN;
        %do k = 1 %to &count_search_term;
            if find(&text_field, "&&search_term_&k") then do position = 1 to (lengthn(&text_field)-lengthn("&&search_term_&k")+1);
                if substr(&text_field,position,lengthn("&&search_term_&k")) = "&&search_term_&k" then do;
                    if position = 1 then do;
                        if substr(&text_field,position+lengthn("&&search_term_&k"),1) in (" ") then do;
                            search_term         = "&&search_term_&k";
                            text_field          = upcase("&text_field");
                            term_position_beg   = position;
                            term_length         = lengthn("&&search_term_&k");
                            term_position_end   = term_position_beg + term_length - 1;
                            output;
                        end;
                        else if substr(&text_field,position+lengthn("&&search_term_&k"),2) in ("S ") then do;
                            search_term         = cats("&&search_term_&k","S");
                            text_field          = upcase("&text_field");
                            term_position_beg   = position;
                            term_length         = lengthn("&&search_term_&k") + 1;
                            term_position_end   = term_position_beg + term_length - 1;
                            output;
                        end;
                    end;
                    else if (substr(&text_field,position-1,1) in (" ")) and
                            (substr(&text_field,position+lengthn("&&search_term_&k"),1) in (" ")) then do;
                        search_term         = "&&search_term_&k";
                        text_field          = upcase("&text_field");
                        term_position_beg   = position;
                        term_length         = lengthn("&&search_term_&k");
                        term_position_end   = term_position_beg + term_length - 1;
                        output;
                    end;
                    else if (substr(&text_field,position-1,1) in (" ")) and
                            (substr(&text_field,position+lengthn("&&search_term_&k"),2) in ("S ")) then do;
                        search_term         = cats("&&search_term_&k","S");
                        text_field          = upcase("&text_field");
                        term_position_beg   = position;
                        term_length         = lengthn("&&search_term_&k") + 1;
                        term_position_end   = term_position_beg + term_length - 1;
                        output;
                    end;
                end;
            end;
            position = .;
        %end;
        drop position term_length;
    run;

%mend;

%MAPPING_SEARCH_TERMS_MINION();

proc print data=mentions noobs;
    var uniq_id search_term term_position_beg term_position_end;
run;
