/* CDC DMI literal-text cleaning step.
   Source: Drug-and-Substance/Drug-Mentions-With-Involvement/Programs/RECORD SELECTION - MINION.sas (Section 4)
   The cleaning DATA step concatenates death-certificate description lines into a chain with catx(" | ", ...),
   uppercases the literal fields, then strips digits and ~45 punctuation symbols via tranwrd and collapses
   runs of spaces. We supply a small sample selected_records set in place of the CSP library dataset; the
   macro loop and tranwrd cleaning logic are reproduced exactly from the repo. */

/* Sample stand-in for temp.selected_records_&year._&part (CSP-resident in production). */
data selected_records;
    length uniq_id 8 DESCR_LIN1 DESCR_LIN2 DESCR_LIN3 DESCR_LIN4 DESCR_LIN5 INJ_DESCR $120;
    infile datalines dsd dlm='|' truncover;
    input uniq_id DESCR_LIN1 $ DESCR_LIN2 $ DESCR_LIN3 $ DESCR_LIN4 $ DESCR_LIN5 $ INJ_DESCR $;
    datalines;
1|ACUTE FENTANYL (TOXICITY)|HEROIN USE-DISORDER|N/A|BLANK|MIXED-DRUG TOXICITY|FOUND@HOME, NO TRAUMA
2|COCAINE & ALCOHOL|2.5 MG/DL|HYPERTENSION|123 MAIN ST.|OXYCODONE+ETHANOL|SELF-ADMIN; OVERDOSE
3|METHAMPHETAMINE|"AGITATED" STATE|N/A|N/A|FENTANYL/HEROIN|UNKNOWN
;
run;

%let year = 2019;
%let part = 1;

data cleaned_records
    (compress = yes
    drop = DESCR_LIN1 DESCR_LIN2 DESCR_LIN3 DESCR_LIN4);
    length  chain $490.             /*Each DESCR_LIN# is 120 characters, plus 3x " | ", plus one buffer character when concatenated*/
            cleaned_chain $490.;    /*Each DESCR_LIN# is 120 characters, plus 3x " | ", plus one buffer character when concatenated*/
    set selected_records;
    chain               = catx(" | ", DESCR_LIN1, DESCR_LIN2, DESCR_LIN3, DESCR_LIN4)||" ";
    cleaned_CHAIN       = upcase(chain);
    cleaned_DESCR_LIN5  = upcase(DESCR_LIN5)||" ";
    cleaned_INJ_DESCR   = upcase(INJ_DESCR)||" ";

    %do i=1 %to 3;
        %put i = &i;
        %if &i = 1 %then %do; %let literal = cleaned_chain; %end;
        %if &i = 2 %then %do; %let literal = cleaned_DESCR_LIN5; %end;
        %if &i = 3 %then %do; %let literal = cleaned_INJ_DESCR; %end;
        &literal=strip(&literal);
        &literal=tranwrd(&literal,"0"," ");
        &literal=tranwrd(&literal,"1"," ");
        &literal=tranwrd(&literal,"2"," ");
        &literal=tranwrd(&literal,"3"," ");
        &literal=tranwrd(&literal,"4"," ");
        &literal=tranwrd(&literal,"5"," ");
        &literal=tranwrd(&literal,"6"," ");
        &literal=tranwrd(&literal,"7"," ");
        &literal=tranwrd(&literal,"8"," ");
        &literal=tranwrd(&literal,"9"," ");
        &literal=tranwrd(&literal,"N/A"," ");
        &literal=tranwrd(&literal,"BLANK"," ");
        &literal=tranwrd(&literal,"`"," ");
        &literal=tranwrd(&literal,"~"," ");
        &literal=tranwrd(&literal,"!"," ");
        &literal=tranwrd(&literal,"@"," ");
        &literal=tranwrd(&literal,"#"," ");
        &literal=tranwrd(&literal,"$"," ");
        &literal=tranwrd(&literal,"%"," ");
        &literal=tranwrd(&literal,"^"," ");
        &literal=tranwrd(&literal,"&"," ");
        &literal=tranwrd(&literal,"*"," ");
        &literal=tranwrd(&literal,"_"," ");
        &literal=tranwrd(&literal,"-"," ");
        &literal=tranwrd(&literal,"+"," ");
        &literal=tranwrd(&literal,"="," ");
        &literal=tranwrd(&literal,"{"," ");
        &literal=tranwrd(&literal,"}"," ");
        &literal=tranwrd(&literal,"["," ");
        &literal=tranwrd(&literal,"]"," ");
        &literal=tranwrd(&literal,"|"," ");
        &literal=tranwrd(&literal,"\"," ");
        &literal=tranwrd(&literal,":"," ");
        &literal=tranwrd(&literal,";"," ");
        &literal=tranwrd(&literal,"<"," ");
        &literal=tranwrd(&literal,">"," ");
        &literal=tranwrd(&literal,","," ");
        &literal=tranwrd(&literal,"."," ");
        &literal=tranwrd(&literal,"?"," ");
        &literal=tranwrd(&literal,"/"," ");
        &literal=tranwrd(&literal,"("," ");
        &literal=tranwrd(&literal,")"," ");
        &literal=tranwrd(&literal,'"'," ");
        &literal=tranwrd(&literal,"'"," ");
        %do j=1 %to 5;
            &literal=tranwrd(&literal,"  "," ");
        %end;
    %end;
run;

proc print data=cleaned_records noobs;
    var uniq_id cleaned_CHAIN cleaned_DESCR_LIN5 cleaned_INJ_DESCR;
run;
