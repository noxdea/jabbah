# frozen_string_literal: true

module Jabbah
  # Character reference decoding per https://html.spec.whatwg.org/#character-reference-state
  module Entities
    # https://html.spec.whatwg.org/entities.json as name_codepoint[_codepoint], where a
    # star marks the names that browsers also accept without the closing semicolon.
    TABLE = <<~TABLE.split.freeze
      AElig_c6* AMP_26* Aacute_c1* Abreve_102 Acirc_c2* Acy_410 Afr_1d504 Agrave_c0* Alpha_391 Amacr_100 And_2a53
      Aogon_104 Aopf_1d538 ApplyFunction_2061 Aring_c5* Ascr_1d49c Assign_2254 Atilde_c3* Auml_c4* Backslash_2216
      Barv_2ae7 Barwed_2306 Bcy_411 Because_2235 Bernoullis_212c Beta_392 Bfr_1d505 Bopf_1d539 Breve_2d8 Bscr_212c
      Bumpeq_224e CHcy_427 COPY_a9* Cacute_106 Cap_22d2 CapitalDifferentialD_2145 Cayleys_212d Ccaron_10c Ccedil_c7*
      Ccirc_108 Cconint_2230 Cdot_10a Cedilla_b8 CenterDot_b7 Cfr_212d Chi_3a7 CircleDot_2299 CircleMinus_2296
      CirclePlus_2295 CircleTimes_2297 ClockwiseContourIntegral_2232 CloseCurlyDoubleQuote_201d CloseCurlyQuote_2019
      Colon_2237 Colone_2a74 Congruent_2261 Conint_222f ContourIntegral_222e Copf_2102 Coproduct_2210
      CounterClockwiseContourIntegral_2233 Cross_2a2f Cscr_1d49e Cup_22d3 CupCap_224d DD_2145 DDotrahd_2911 DJcy_402
      DScy_405 DZcy_40f Dagger_2021 Darr_21a1 Dashv_2ae4 Dcaron_10e Dcy_414 Del_2207 Delta_394 Dfr_1d507
      DiacriticalAcute_b4 DiacriticalDot_2d9 DiacriticalDoubleAcute_2dd DiacriticalGrave_60 DiacriticalTilde_2dc
      Diamond_22c4 DifferentialD_2146 Dopf_1d53b Dot_a8 DotDot_20dc DotEqual_2250 DoubleContourIntegral_222f
      DoubleDot_a8 DoubleDownArrow_21d3 DoubleLeftArrow_21d0 DoubleLeftRightArrow_21d4 DoubleLeftTee_2ae4
      DoubleLongLeftArrow_27f8 DoubleLongLeftRightArrow_27fa DoubleLongRightArrow_27f9 DoubleRightArrow_21d2
      DoubleRightTee_22a8 DoubleUpArrow_21d1 DoubleUpDownArrow_21d5 DoubleVerticalBar_2225 DownArrow_2193
      DownArrowBar_2913 DownArrowUpArrow_21f5 DownBreve_311 DownLeftRightVector_2950 DownLeftTeeVector_295e
      DownLeftVector_21bd DownLeftVectorBar_2956 DownRightTeeVector_295f DownRightVector_21c1
      DownRightVectorBar_2957 DownTee_22a4 DownTeeArrow_21a7 Downarrow_21d3 Dscr_1d49f Dstrok_110 ENG_14a ETH_d0*
      Eacute_c9* Ecaron_11a Ecirc_ca* Ecy_42d Edot_116 Efr_1d508 Egrave_c8* Element_2208 Emacr_112
      EmptySmallSquare_25fb EmptyVerySmallSquare_25ab Eogon_118 Eopf_1d53c Epsilon_395 Equal_2a75 EqualTilde_2242
      Equilibrium_21cc Escr_2130 Esim_2a73 Eta_397 Euml_cb* Exists_2203 ExponentialE_2147 Fcy_424 Ffr_1d509
      FilledSmallSquare_25fc FilledVerySmallSquare_25aa Fopf_1d53d ForAll_2200 Fouriertrf_2131 Fscr_2131 GJcy_403
      GT_3e* Gamma_393 Gammad_3dc Gbreve_11e Gcedil_122 Gcirc_11c Gcy_413 Gdot_120 Gfr_1d50a Gg_22d9 Gopf_1d53e
      GreaterEqual_2265 GreaterEqualLess_22db GreaterFullEqual_2267 GreaterGreater_2aa2 GreaterLess_2277
      GreaterSlantEqual_2a7e GreaterTilde_2273 Gscr_1d4a2 Gt_226b HARDcy_42a Hacek_2c7 Hat_5e Hcirc_124 Hfr_210c
      HilbertSpace_210b Hopf_210d HorizontalLine_2500 Hscr_210b Hstrok_126 HumpDownHump_224e HumpEqual_224f IEcy_415
      IJlig_132 IOcy_401 Iacute_cd* Icirc_ce* Icy_418 Idot_130 Ifr_2111 Igrave_cc* Im_2111 Imacr_12a ImaginaryI_2148
      Implies_21d2 Int_222c Integral_222b Intersection_22c2 InvisibleComma_2063 InvisibleTimes_2062 Iogon_12e
      Iopf_1d540 Iota_399 Iscr_2110 Itilde_128 Iukcy_406 Iuml_cf* Jcirc_134 Jcy_419 Jfr_1d50d Jopf_1d541 Jscr_1d4a5
      Jsercy_408 Jukcy_404 KHcy_425 KJcy_40c Kappa_39a Kcedil_136 Kcy_41a Kfr_1d50e Kopf_1d542 Kscr_1d4a6 LJcy_409
      LT_3c* Lacute_139 Lambda_39b Lang_27ea Laplacetrf_2112 Larr_219e Lcaron_13d Lcedil_13b Lcy_41b
      LeftAngleBracket_27e8 LeftArrow_2190 LeftArrowBar_21e4 LeftArrowRightArrow_21c6 LeftCeiling_2308
      LeftDoubleBracket_27e6 LeftDownTeeVector_2961 LeftDownVector_21c3 LeftDownVectorBar_2959 LeftFloor_230a
      LeftRightArrow_2194 LeftRightVector_294e LeftTee_22a3 LeftTeeArrow_21a4 LeftTeeVector_295a LeftTriangle_22b2
      LeftTriangleBar_29cf LeftTriangleEqual_22b4 LeftUpDownVector_2951 LeftUpTeeVector_2960 LeftUpVector_21bf
      LeftUpVectorBar_2958 LeftVector_21bc LeftVectorBar_2952 Leftarrow_21d0 Leftrightarrow_21d4
      LessEqualGreater_22da LessFullEqual_2266 LessGreater_2276 LessLess_2aa1 LessSlantEqual_2a7d LessTilde_2272
      Lfr_1d50f Ll_22d8 Lleftarrow_21da Lmidot_13f LongLeftArrow_27f5 LongLeftRightArrow_27f7 LongRightArrow_27f6
      Longleftarrow_27f8 Longleftrightarrow_27fa Longrightarrow_27f9 Lopf_1d543 LowerLeftArrow_2199
      LowerRightArrow_2198 Lscr_2112 Lsh_21b0 Lstrok_141 Lt_226a Map_2905 Mcy_41c MediumSpace_205f Mellintrf_2133
      Mfr_1d510 MinusPlus_2213 Mopf_1d544 Mscr_2133 Mu_39c NJcy_40a Nacute_143 Ncaron_147 Ncedil_145 Ncy_41d
      NegativeMediumSpace_200b NegativeThickSpace_200b NegativeThinSpace_200b NegativeVeryThinSpace_200b
      NestedGreaterGreater_226b NestedLessLess_226a NewLine_a Nfr_1d511 NoBreak_2060 NonBreakingSpace_a0 Nopf_2115
      Not_2aec NotCongruent_2262 NotCupCap_226d NotDoubleVerticalBar_2226 NotElement_2209 NotEqual_2260
      NotEqualTilde_2242_338 NotExists_2204 NotGreater_226f NotGreaterEqual_2271 NotGreaterFullEqual_2267_338
      NotGreaterGreater_226b_338 NotGreaterLess_2279 NotGreaterSlantEqual_2a7e_338 NotGreaterTilde_2275
      NotHumpDownHump_224e_338 NotHumpEqual_224f_338 NotLeftTriangle_22ea NotLeftTriangleBar_29cf_338
      NotLeftTriangleEqual_22ec NotLess_226e NotLessEqual_2270 NotLessGreater_2278 NotLessLess_226a_338
      NotLessSlantEqual_2a7d_338 NotLessTilde_2274 NotNestedGreaterGreater_2aa2_338 NotNestedLessLess_2aa1_338
      NotPrecedes_2280 NotPrecedesEqual_2aaf_338 NotPrecedesSlantEqual_22e0 NotReverseElement_220c
      NotRightTriangle_22eb NotRightTriangleBar_29d0_338 NotRightTriangleEqual_22ed NotSquareSubset_228f_338
      NotSquareSubsetEqual_22e2 NotSquareSuperset_2290_338 NotSquareSupersetEqual_22e3 NotSubset_2282_20d2
      NotSubsetEqual_2288 NotSucceeds_2281 NotSucceedsEqual_2ab0_338 NotSucceedsSlantEqual_22e1
      NotSucceedsTilde_227f_338 NotSuperset_2283_20d2 NotSupersetEqual_2289 NotTilde_2241 NotTildeEqual_2244
      NotTildeFullEqual_2247 NotTildeTilde_2249 NotVerticalBar_2224 Nscr_1d4a9 Ntilde_d1* Nu_39d OElig_152
      Oacute_d3* Ocirc_d4* Ocy_41e Odblac_150 Ofr_1d512 Ograve_d2* Omacr_14c Omega_3a9 Omicron_39f Oopf_1d546
      OpenCurlyDoubleQuote_201c OpenCurlyQuote_2018 Or_2a54 Oscr_1d4aa Oslash_d8* Otilde_d5* Otimes_2a37 Ouml_d6*
      OverBar_203e OverBrace_23de OverBracket_23b4 OverParenthesis_23dc PartialD_2202 Pcy_41f Pfr_1d513 Phi_3a6
      Pi_3a0 PlusMinus_b1 Poincareplane_210c Popf_2119 Pr_2abb Precedes_227a PrecedesEqual_2aaf
      PrecedesSlantEqual_227c PrecedesTilde_227e Prime_2033 Product_220f Proportion_2237 Proportional_221d
      Pscr_1d4ab Psi_3a8 QUOT_22* Qfr_1d514 Qopf_211a Qscr_1d4ac RBarr_2910 REG_ae* Racute_154 Rang_27eb Rarr_21a0
      Rarrtl_2916 Rcaron_158 Rcedil_156 Rcy_420 Re_211c ReverseElement_220b ReverseEquilibrium_21cb
      ReverseUpEquilibrium_296f Rfr_211c Rho_3a1 RightAngleBracket_27e9 RightArrow_2192 RightArrowBar_21e5
      RightArrowLeftArrow_21c4 RightCeiling_2309 RightDoubleBracket_27e7 RightDownTeeVector_295d
      RightDownVector_21c2 RightDownVectorBar_2955 RightFloor_230b RightTee_22a2 RightTeeArrow_21a6
      RightTeeVector_295b RightTriangle_22b3 RightTriangleBar_29d0 RightTriangleEqual_22b5 RightUpDownVector_294f
      RightUpTeeVector_295c RightUpVector_21be RightUpVectorBar_2954 RightVector_21c0 RightVectorBar_2953
      Rightarrow_21d2 Ropf_211d RoundImplies_2970 Rrightarrow_21db Rscr_211b Rsh_21b1 RuleDelayed_29f4 SHCHcy_429
      SHcy_428 SOFTcy_42c Sacute_15a Sc_2abc Scaron_160 Scedil_15e Scirc_15c Scy_421 Sfr_1d516 ShortDownArrow_2193
      ShortLeftArrow_2190 ShortRightArrow_2192 ShortUpArrow_2191 Sigma_3a3 SmallCircle_2218 Sopf_1d54a Sqrt_221a
      Square_25a1 SquareIntersection_2293 SquareSubset_228f SquareSubsetEqual_2291 SquareSuperset_2290
      SquareSupersetEqual_2292 SquareUnion_2294 Sscr_1d4ae Star_22c6 Sub_22d0 Subset_22d0 SubsetEqual_2286
      Succeeds_227b SucceedsEqual_2ab0 SucceedsSlantEqual_227d SucceedsTilde_227f SuchThat_220b Sum_2211 Sup_22d1
      Superset_2283 SupersetEqual_2287 Supset_22d1 THORN_de* TRADE_2122 TSHcy_40b TScy_426 Tab_9 Tau_3a4 Tcaron_164
      Tcedil_162 Tcy_422 Tfr_1d517 Therefore_2234 Theta_398 ThickSpace_205f_200a ThinSpace_2009 Tilde_223c
      TildeEqual_2243 TildeFullEqual_2245 TildeTilde_2248 Topf_1d54b TripleDot_20db Tscr_1d4af Tstrok_166 Uacute_da*
      Uarr_219f Uarrocir_2949 Ubrcy_40e Ubreve_16c Ucirc_db* Ucy_423 Udblac_170 Ufr_1d518 Ugrave_d9* Umacr_16a
      UnderBar_5f UnderBrace_23df UnderBracket_23b5 UnderParenthesis_23dd Union_22c3 UnionPlus_228e Uogon_172
      Uopf_1d54c UpArrow_2191 UpArrowBar_2912 UpArrowDownArrow_21c5 UpDownArrow_2195 UpEquilibrium_296e UpTee_22a5
      UpTeeArrow_21a5 Uparrow_21d1 Updownarrow_21d5 UpperLeftArrow_2196 UpperRightArrow_2197 Upsi_3d2 Upsilon_3a5
      Uring_16e Uscr_1d4b0 Utilde_168 Uuml_dc* VDash_22ab Vbar_2aeb Vcy_412 Vdash_22a9 Vdashl_2ae6 Vee_22c1
      Verbar_2016 Vert_2016 VerticalBar_2223 VerticalLine_7c VerticalSeparator_2758 VerticalTilde_2240
      VeryThinSpace_200a Vfr_1d519 Vopf_1d54d Vscr_1d4b1 Vvdash_22aa Wcirc_174 Wedge_22c0 Wfr_1d51a Wopf_1d54e
      Wscr_1d4b2 Xfr_1d51b Xi_39e Xopf_1d54f Xscr_1d4b3 YAcy_42f YIcy_407 YUcy_42e Yacute_dd* Ycirc_176 Ycy_42b
      Yfr_1d51c Yopf_1d550 Yscr_1d4b4 Yuml_178 ZHcy_416 Zacute_179 Zcaron_17d Zcy_417 Zdot_17b ZeroWidthSpace_200b
      Zeta_396 Zfr_2128 Zopf_2124 Zscr_1d4b5 aacute_e1* abreve_103 ac_223e acE_223e_333 acd_223f acirc_e2* acute_b4*
      acy_430 aelig_e6* af_2061 afr_1d51e agrave_e0* alefsym_2135 aleph_2135 alpha_3b1 amacr_101 amalg_2a3f amp_26*
      and_2227 andand_2a55 andd_2a5c andslope_2a58 andv_2a5a ang_2220 ange_29a4 angle_2220 angmsd_2221 angmsdaa_29a8
      angmsdab_29a9 angmsdac_29aa angmsdad_29ab angmsdae_29ac angmsdaf_29ad angmsdag_29ae angmsdah_29af angrt_221f
      angrtvb_22be angrtvbd_299d angsph_2222 angst_c5 angzarr_237c aogon_105 aopf_1d552 ap_2248 apE_2a70 apacir_2a6f
      ape_224a apid_224b apos_27 approx_2248 approxeq_224a aring_e5* ascr_1d4b6 ast_2a asymp_2248 asympeq_224d
      atilde_e3* auml_e4* awconint_2233 awint_2a11 bNot_2aed backcong_224c backepsilon_3f6 backprime_2035
      backsim_223d backsimeq_22cd barvee_22bd barwed_2305 barwedge_2305 bbrk_23b5 bbrktbrk_23b6 bcong_224c bcy_431
      bdquo_201e becaus_2235 because_2235 bemptyv_29b0 bepsi_3f6 bernou_212c beta_3b2 beth_2136 between_226c
      bfr_1d51f bigcap_22c2 bigcirc_25ef bigcup_22c3 bigodot_2a00 bigoplus_2a01 bigotimes_2a02 bigsqcup_2a06
      bigstar_2605 bigtriangledown_25bd bigtriangleup_25b3 biguplus_2a04 bigvee_22c1 bigwedge_22c0 bkarow_290d
      blacklozenge_29eb blacksquare_25aa blacktriangle_25b4 blacktriangledown_25be blacktriangleleft_25c2
      blacktriangleright_25b8 blank_2423 blk12_2592 blk14_2591 blk34_2593 block_2588 bne_3d_20e5 bnequiv_2261_20e5
      bnot_2310 bopf_1d553 bot_22a5 bottom_22a5 bowtie_22c8 boxDL_2557 boxDR_2554 boxDl_2556 boxDr_2553 boxH_2550
      boxHD_2566 boxHU_2569 boxHd_2564 boxHu_2567 boxUL_255d boxUR_255a boxUl_255c boxUr_2559 boxV_2551 boxVH_256c
      boxVL_2563 boxVR_2560 boxVh_256b boxVl_2562 boxVr_255f boxbox_29c9 boxdL_2555 boxdR_2552 boxdl_2510 boxdr_250c
      boxh_2500 boxhD_2565 boxhU_2568 boxhd_252c boxhu_2534 boxminus_229f boxplus_229e boxtimes_22a0 boxuL_255b
      boxuR_2558 boxul_2518 boxur_2514 boxv_2502 boxvH_256a boxvL_2561 boxvR_255e boxvh_253c boxvl_2524 boxvr_251c
      bprime_2035 breve_2d8 brvbar_a6* bscr_1d4b7 bsemi_204f bsim_223d bsime_22cd bsol_5c bsolb_29c5 bsolhsub_27c8
      bull_2022 bullet_2022 bump_224e bumpE_2aae bumpe_224f bumpeq_224f cacute_107 cap_2229 capand_2a44
      capbrcup_2a49 capcap_2a4b capcup_2a47 capdot_2a40 caps_2229_fe00 caret_2041 caron_2c7 ccaps_2a4d ccaron_10d
      ccedil_e7* ccirc_109 ccups_2a4c ccupssm_2a50 cdot_10b cedil_b8* cemptyv_29b2 cent_a2* centerdot_b7 cfr_1d520
      chcy_447 check_2713 checkmark_2713 chi_3c7 cir_25cb cirE_29c3 circ_2c6 circeq_2257 circlearrowleft_21ba
      circlearrowright_21bb circledR_ae circledS_24c8 circledast_229b circledcirc_229a circleddash_229d cire_2257
      cirfnint_2a10 cirmid_2aef cirscir_29c2 clubs_2663 clubsuit_2663 colon_3a colone_2254 coloneq_2254 comma_2c
      commat_40 comp_2201 compfn_2218 complement_2201 complexes_2102 cong_2245 congdot_2a6d conint_222e copf_1d554
      coprod_2210 copy_a9* copysr_2117 crarr_21b5 cross_2717 cscr_1d4b8 csub_2acf csube_2ad1 csup_2ad0 csupe_2ad2
      ctdot_22ef cudarrl_2938 cudarrr_2935 cuepr_22de cuesc_22df cularr_21b6 cularrp_293d cup_222a cupbrcap_2a48
      cupcap_2a46 cupcup_2a4a cupdot_228d cupor_2a45 cups_222a_fe00 curarr_21b7 curarrm_293c curlyeqprec_22de
      curlyeqsucc_22df curlyvee_22ce curlywedge_22cf curren_a4* curvearrowleft_21b6 curvearrowright_21b7 cuvee_22ce
      cuwed_22cf cwconint_2232 cwint_2231 cylcty_232d dArr_21d3 dHar_2965 dagger_2020 daleth_2138 darr_2193
      dash_2010 dashv_22a3 dbkarow_290f dblac_2dd dcaron_10f dcy_434 dd_2146 ddagger_2021 ddarr_21ca ddotseq_2a77
      deg_b0* delta_3b4 demptyv_29b1 dfisht_297f dfr_1d521 dharl_21c3 dharr_21c2 diam_22c4 diamond_22c4
      diamondsuit_2666 diams_2666 die_a8 digamma_3dd disin_22f2 div_f7 divide_f7* divideontimes_22c7 divonx_22c7
      djcy_452 dlcorn_231e dlcrop_230d dollar_24 dopf_1d555 dot_2d9 doteq_2250 doteqdot_2251 dotminus_2238
      dotplus_2214 dotsquare_22a1 doublebarwedge_2306 downarrow_2193 downdownarrows_21ca downharpoonleft_21c3
      downharpoonright_21c2 drbkarow_2910 drcorn_231f drcrop_230c dscr_1d4b9 dscy_455 dsol_29f6 dstrok_111
      dtdot_22f1 dtri_25bf dtrif_25be duarr_21f5 duhar_296f dwangle_29a6 dzcy_45f dzigrarr_27ff eDDot_2a77 eDot_2251
      eacute_e9* easter_2a6e ecaron_11b ecir_2256 ecirc_ea* ecolon_2255 ecy_44d edot_117 ee_2147 efDot_2252
      efr_1d522 eg_2a9a egrave_e8* egs_2a96 egsdot_2a98 el_2a99 elinters_23e7 ell_2113 els_2a95 elsdot_2a97
      emacr_113 empty_2205 emptyset_2205 emptyv_2205 emsp13_2004 emsp14_2005 emsp_2003 eng_14b ensp_2002 eogon_119
      eopf_1d556 epar_22d5 eparsl_29e3 eplus_2a71 epsi_3b5 epsilon_3b5 epsiv_3f5 eqcirc_2256 eqcolon_2255 eqsim_2242
      eqslantgtr_2a96 eqslantless_2a95 equals_3d equest_225f equiv_2261 equivDD_2a78 eqvparsl_29e5 erDot_2253
      erarr_2971 escr_212f esdot_2250 esim_2242 eta_3b7 eth_f0* euml_eb* euro_20ac excl_21 exist_2203
      expectation_2130 exponentiale_2147 fallingdotseq_2252 fcy_444 female_2640 ffilig_fb03 fflig_fb00 ffllig_fb04
      ffr_1d523 filig_fb01 fjlig_66_6a flat_266d fllig_fb02 fltns_25b1 fnof_192 fopf_1d557 forall_2200 fork_22d4
      forkv_2ad9 fpartint_2a0d frac12_bd* frac13_2153 frac14_bc* frac15_2155 frac16_2159 frac18_215b frac23_2154
      frac25_2156 frac34_be* frac35_2157 frac38_215c frac45_2158 frac56_215a frac58_215d frac78_215e frasl_2044
      frown_2322 fscr_1d4bb gE_2267 gEl_2a8c gacute_1f5 gamma_3b3 gammad_3dd gap_2a86 gbreve_11f gcirc_11d gcy_433
      gdot_121 ge_2265 gel_22db geq_2265 geqq_2267 geqslant_2a7e ges_2a7e gescc_2aa9 gesdot_2a80 gesdoto_2a82
      gesdotol_2a84 gesl_22db_fe00 gesles_2a94 gfr_1d524 gg_226b ggg_22d9 gimel_2137 gjcy_453 gl_2277 glE_2a92
      gla_2aa5 glj_2aa4 gnE_2269 gnap_2a8a gnapprox_2a8a gne_2a88 gneq_2a88 gneqq_2269 gnsim_22e7 gopf_1d558
      grave_60 gscr_210a gsim_2273 gsime_2a8e gsiml_2a90 gt_3e* gtcc_2aa7 gtcir_2a7a gtdot_22d7 gtlPar_2995
      gtquest_2a7c gtrapprox_2a86 gtrarr_2978 gtrdot_22d7 gtreqless_22db gtreqqless_2a8c gtrless_2277 gtrsim_2273
      gvertneqq_2269_fe00 gvnE_2269_fe00 hArr_21d4 hairsp_200a half_bd hamilt_210b hardcy_44a harr_2194 harrcir_2948
      harrw_21ad hbar_210f hcirc_125 hearts_2665 heartsuit_2665 hellip_2026 hercon_22b9 hfr_1d525 hksearow_2925
      hkswarow_2926 hoarr_21ff homtht_223b hookleftarrow_21a9 hookrightarrow_21aa hopf_1d559 horbar_2015 hscr_1d4bd
      hslash_210f hstrok_127 hybull_2043 hyphen_2010 iacute_ed* ic_2063 icirc_ee* icy_438 iecy_435 iexcl_a1*
      iff_21d4 ifr_1d526 igrave_ec* ii_2148 iiiint_2a0c iiint_222d iinfin_29dc iiota_2129 ijlig_133 imacr_12b
      image_2111 imagline_2110 imagpart_2111 imath_131 imof_22b7 imped_1b5 in_2208 incare_2105 infin_221e
      infintie_29dd inodot_131 int_222b intcal_22ba integers_2124 intercal_22ba intlarhk_2a17 intprod_2a3c iocy_451
      iogon_12f iopf_1d55a iota_3b9 iprod_2a3c iquest_bf* iscr_1d4be isin_2208 isinE_22f9 isindot_22f5 isins_22f4
      isinsv_22f3 isinv_2208 it_2062 itilde_129 iukcy_456 iuml_ef* jcirc_135 jcy_439 jfr_1d527 jmath_237 jopf_1d55b
      jscr_1d4bf jsercy_458 jukcy_454 kappa_3ba kappav_3f0 kcedil_137 kcy_43a kfr_1d528 kgreen_138 khcy_445 kjcy_45c
      kopf_1d55c kscr_1d4c0 lAarr_21da lArr_21d0 lAtail_291b lBarr_290e lE_2266 lEg_2a8b lHar_2962 lacute_13a
      laemptyv_29b4 lagran_2112 lambda_3bb lang_27e8 langd_2991 langle_27e8 lap_2a85 laquo_ab* larr_2190 larrb_21e4
      larrbfs_291f larrfs_291d larrhk_21a9 larrlp_21ab larrpl_2939 larrsim_2973 larrtl_21a2 lat_2aab latail_2919
      late_2aad lates_2aad_fe00 lbarr_290c lbbrk_2772 lbrace_7b lbrack_5b lbrke_298b lbrksld_298f lbrkslu_298d
      lcaron_13e lcedil_13c lceil_2308 lcub_7b lcy_43b ldca_2936 ldquo_201c ldquor_201e ldrdhar_2967 ldrushar_294b
      ldsh_21b2 le_2264 leftarrow_2190 leftarrowtail_21a2 leftharpoondown_21bd leftharpoonup_21bc
      leftleftarrows_21c7 leftrightarrow_2194 leftrightarrows_21c6 leftrightharpoons_21cb leftrightsquigarrow_21ad
      leftthreetimes_22cb leg_22da leq_2264 leqq_2266 leqslant_2a7d les_2a7d lescc_2aa8 lesdot_2a7f lesdoto_2a81
      lesdotor_2a83 lesg_22da_fe00 lesges_2a93 lessapprox_2a85 lessdot_22d6 lesseqgtr_22da lesseqqgtr_2a8b
      lessgtr_2276 lesssim_2272 lfisht_297c lfloor_230a lfr_1d529 lg_2276 lgE_2a91 lhard_21bd lharu_21bc lharul_296a
      lhblk_2584 ljcy_459 ll_226a llarr_21c7 llcorner_231e llhard_296b lltri_25fa lmidot_140 lmoust_23b0
      lmoustache_23b0 lnE_2268 lnap_2a89 lnapprox_2a89 lne_2a87 lneq_2a87 lneqq_2268 lnsim_22e6 loang_27ec
      loarr_21fd lobrk_27e6 longleftarrow_27f5 longleftrightarrow_27f7 longmapsto_27fc longrightarrow_27f6
      looparrowleft_21ab looparrowright_21ac lopar_2985 lopf_1d55d loplus_2a2d lotimes_2a34 lowast_2217 lowbar_5f
      loz_25ca lozenge_25ca lozf_29eb lpar_28 lparlt_2993 lrarr_21c6 lrcorner_231f lrhar_21cb lrhard_296d lrm_200e
      lrtri_22bf lsaquo_2039 lscr_1d4c1 lsh_21b0 lsim_2272 lsime_2a8d lsimg_2a8f lsqb_5b lsquo_2018 lsquor_201a
      lstrok_142 lt_3c* ltcc_2aa6 ltcir_2a79 ltdot_22d6 lthree_22cb ltimes_22c9 ltlarr_2976 ltquest_2a7b ltrPar_2996
      ltri_25c3 ltrie_22b4 ltrif_25c2 lurdshar_294a luruhar_2966 lvertneqq_2268_fe00 lvnE_2268_fe00 mDDot_223a
      macr_af* male_2642 malt_2720 maltese_2720 map_21a6 mapsto_21a6 mapstodown_21a7 mapstoleft_21a4 mapstoup_21a5
      marker_25ae mcomma_2a29 mcy_43c mdash_2014 measuredangle_2221 mfr_1d52a mho_2127 micro_b5* mid_2223 midast_2a
      midcir_2af0 middot_b7* minus_2212 minusb_229f minusd_2238 minusdu_2a2a mlcp_2adb mldr_2026 mnplus_2213
      models_22a7 mopf_1d55e mp_2213 mscr_1d4c2 mstpos_223e mu_3bc multimap_22b8 mumap_22b8 nGg_22d9_338
      nGt_226b_20d2 nGtv_226b_338 nLeftarrow_21cd nLeftrightarrow_21ce nLl_22d8_338 nLt_226a_20d2 nLtv_226a_338
      nRightarrow_21cf nVDash_22af nVdash_22ae nabla_2207 nacute_144 nang_2220_20d2 nap_2249 napE_2a70_338
      napid_224b_338 napos_149 napprox_2249 natur_266e natural_266e naturals_2115 nbsp_a0* nbump_224e_338
      nbumpe_224f_338 ncap_2a43 ncaron_148 ncedil_146 ncong_2247 ncongdot_2a6d_338 ncup_2a42 ncy_43d ndash_2013
      ne_2260 neArr_21d7 nearhk_2924 nearr_2197 nearrow_2197 nedot_2250_338 nequiv_2262 nesear_2928 nesim_2242_338
      nexist_2204 nexists_2204 nfr_1d52b ngE_2267_338 nge_2271 ngeq_2271 ngeqq_2267_338 ngeqslant_2a7e_338
      nges_2a7e_338 ngsim_2275 ngt_226f ngtr_226f nhArr_21ce nharr_21ae nhpar_2af2 ni_220b nis_22fc nisd_22fa
      niv_220b njcy_45a nlArr_21cd nlE_2266_338 nlarr_219a nldr_2025 nle_2270 nleftarrow_219a nleftrightarrow_21ae
      nleq_2270 nleqq_2266_338 nleqslant_2a7d_338 nles_2a7d_338 nless_226e nlsim_2274 nlt_226e nltri_22ea
      nltrie_22ec nmid_2224 nopf_1d55f not_ac* notin_2209 notinE_22f9_338 notindot_22f5_338 notinva_2209
      notinvb_22f7 notinvc_22f6 notni_220c notniva_220c notnivb_22fe notnivc_22fd npar_2226 nparallel_2226
      nparsl_2afd_20e5 npart_2202_338 npolint_2a14 npr_2280 nprcue_22e0 npre_2aaf_338 nprec_2280 npreceq_2aaf_338
      nrArr_21cf nrarr_219b nrarrc_2933_338 nrarrw_219d_338 nrightarrow_219b nrtri_22eb nrtrie_22ed nsc_2281
      nsccue_22e1 nsce_2ab0_338 nscr_1d4c3 nshortmid_2224 nshortparallel_2226 nsim_2241 nsime_2244 nsimeq_2244
      nsmid_2224 nspar_2226 nsqsube_22e2 nsqsupe_22e3 nsub_2284 nsubE_2ac5_338 nsube_2288 nsubset_2282_20d2
      nsubseteq_2288 nsubseteqq_2ac5_338 nsucc_2281 nsucceq_2ab0_338 nsup_2285 nsupE_2ac6_338 nsupe_2289
      nsupset_2283_20d2 nsupseteq_2289 nsupseteqq_2ac6_338 ntgl_2279 ntilde_f1* ntlg_2278 ntriangleleft_22ea
      ntrianglelefteq_22ec ntriangleright_22eb ntrianglerighteq_22ed nu_3bd num_23 numero_2116 numsp_2007
      nvDash_22ad nvHarr_2904 nvap_224d_20d2 nvdash_22ac nvge_2265_20d2 nvgt_3e_20d2 nvinfin_29de nvlArr_2902
      nvle_2264_20d2 nvlt_3c_20d2 nvltrie_22b4_20d2 nvrArr_2903 nvrtrie_22b5_20d2 nvsim_223c_20d2 nwArr_21d6
      nwarhk_2923 nwarr_2196 nwarrow_2196 nwnear_2927 oS_24c8 oacute_f3* oast_229b ocir_229a ocirc_f4* ocy_43e
      odash_229d odblac_151 odiv_2a38 odot_2299 odsold_29bc oelig_153 ofcir_29bf ofr_1d52c ogon_2db ograve_f2*
      ogt_29c1 ohbar_29b5 ohm_3a9 oint_222e olarr_21ba olcir_29be olcross_29bb oline_203e olt_29c0 omacr_14d
      omega_3c9 omicron_3bf omid_29b6 ominus_2296 oopf_1d560 opar_29b7 operp_29b9 oplus_2295 or_2228 orarr_21bb
      ord_2a5d order_2134 orderof_2134 ordf_aa* ordm_ba* origof_22b6 oror_2a56 orslope_2a57 orv_2a5b oscr_2134
      oslash_f8* osol_2298 otilde_f5* otimes_2297 otimesas_2a36 ouml_f6* ovbar_233d par_2225 para_b6* parallel_2225
      parsim_2af3 parsl_2afd part_2202 pcy_43f percnt_25 period_2e permil_2030 perp_22a5 pertenk_2031 pfr_1d52d
      phi_3c6 phiv_3d5 phmmat_2133 phone_260e pi_3c0 pitchfork_22d4 piv_3d6 planck_210f planckh_210e plankv_210f
      plus_2b plusacir_2a23 plusb_229e pluscir_2a22 plusdo_2214 plusdu_2a25 pluse_2a72 plusmn_b1* plussim_2a26
      plustwo_2a27 pm_b1 pointint_2a15 popf_1d561 pound_a3* pr_227a prE_2ab3 prap_2ab7 prcue_227c pre_2aaf prec_227a
      precapprox_2ab7 preccurlyeq_227c preceq_2aaf precnapprox_2ab9 precneqq_2ab5 precnsim_22e8 precsim_227e
      prime_2032 primes_2119 prnE_2ab5 prnap_2ab9 prnsim_22e8 prod_220f profalar_232e profline_2312 profsurf_2313
      prop_221d propto_221d prsim_227e prurel_22b0 pscr_1d4c5 psi_3c8 puncsp_2008 qfr_1d52e qint_2a0c qopf_1d562
      qprime_2057 qscr_1d4c6 quaternions_210d quatint_2a16 quest_3f questeq_225f quot_22* rAarr_21db rArr_21d2
      rAtail_291c rBarr_290f rHar_2964 race_223d_331 racute_155 radic_221a raemptyv_29b3 rang_27e9 rangd_2992
      range_29a5 rangle_27e9 raquo_bb* rarr_2192 rarrap_2975 rarrb_21e5 rarrbfs_2920 rarrc_2933 rarrfs_291e
      rarrhk_21aa rarrlp_21ac rarrpl_2945 rarrsim_2974 rarrtl_21a3 rarrw_219d ratail_291a ratio_2236 rationals_211a
      rbarr_290d rbbrk_2773 rbrace_7d rbrack_5d rbrke_298c rbrksld_298e rbrkslu_2990 rcaron_159 rcedil_157
      rceil_2309 rcub_7d rcy_440 rdca_2937 rdldhar_2969 rdquo_201d rdquor_201d rdsh_21b3 real_211c realine_211b
      realpart_211c reals_211d rect_25ad reg_ae* rfisht_297d rfloor_230b rfr_1d52f rhard_21c1 rharu_21c0 rharul_296c
      rho_3c1 rhov_3f1 rightarrow_2192 rightarrowtail_21a3 rightharpoondown_21c1 rightharpoonup_21c0
      rightleftarrows_21c4 rightleftharpoons_21cc rightrightarrows_21c9 rightsquigarrow_219d rightthreetimes_22cc
      ring_2da risingdotseq_2253 rlarr_21c4 rlhar_21cc rlm_200f rmoust_23b1 rmoustache_23b1 rnmid_2aee roang_27ed
      roarr_21fe robrk_27e7 ropar_2986 ropf_1d563 roplus_2a2e rotimes_2a35 rpar_29 rpargt_2994 rppolint_2a12
      rrarr_21c9 rsaquo_203a rscr_1d4c7 rsh_21b1 rsqb_5d rsquo_2019 rsquor_2019 rthree_22cc rtimes_22ca rtri_25b9
      rtrie_22b5 rtrif_25b8 rtriltri_29ce ruluhar_2968 rx_211e sacute_15b sbquo_201a sc_227b scE_2ab4 scap_2ab8
      scaron_161 sccue_227d sce_2ab0 scedil_15f scirc_15d scnE_2ab6 scnap_2aba scnsim_22e9 scpolint_2a13 scsim_227f
      scy_441 sdot_22c5 sdotb_22a1 sdote_2a66 seArr_21d8 searhk_2925 searr_2198 searrow_2198 sect_a7* semi_3b
      seswar_2929 setminus_2216 setmn_2216 sext_2736 sfr_1d530 sfrown_2322 sharp_266f shchcy_449 shcy_448
      shortmid_2223 shortparallel_2225 shy_ad* sigma_3c3 sigmaf_3c2 sigmav_3c2 sim_223c simdot_2a6a sime_2243
      simeq_2243 simg_2a9e simgE_2aa0 siml_2a9d simlE_2a9f simne_2246 simplus_2a24 simrarr_2972 slarr_2190
      smallsetminus_2216 smashp_2a33 smeparsl_29e4 smid_2223 smile_2323 smt_2aaa smte_2aac smtes_2aac_fe00
      softcy_44c sol_2f solb_29c4 solbar_233f sopf_1d564 spades_2660 spadesuit_2660 spar_2225 sqcap_2293
      sqcaps_2293_fe00 sqcup_2294 sqcups_2294_fe00 sqsub_228f sqsube_2291 sqsubset_228f sqsubseteq_2291 sqsup_2290
      sqsupe_2292 sqsupset_2290 sqsupseteq_2292 squ_25a1 square_25a1 squarf_25aa squf_25aa srarr_2192 sscr_1d4c8
      ssetmn_2216 ssmile_2323 sstarf_22c6 star_2606 starf_2605 straightepsilon_3f5 straightphi_3d5 strns_af sub_2282
      subE_2ac5 subdot_2abd sube_2286 subedot_2ac3 submult_2ac1 subnE_2acb subne_228a subplus_2abf subrarr_2979
      subset_2282 subseteq_2286 subseteqq_2ac5 subsetneq_228a subsetneqq_2acb subsim_2ac7 subsub_2ad5 subsup_2ad3
      succ_227b succapprox_2ab8 succcurlyeq_227d succeq_2ab0 succnapprox_2aba succneqq_2ab6 succnsim_22e9
      succsim_227f sum_2211 sung_266a sup1_b9* sup2_b2* sup3_b3* sup_2283 supE_2ac6 supdot_2abe supdsub_2ad8
      supe_2287 supedot_2ac4 suphsol_27c9 suphsub_2ad7 suplarr_297b supmult_2ac2 supnE_2acc supne_228b supplus_2ac0
      supset_2283 supseteq_2287 supseteqq_2ac6 supsetneq_228b supsetneqq_2acc supsim_2ac8 supsub_2ad4 supsup_2ad6
      swArr_21d9 swarhk_2926 swarr_2199 swarrow_2199 swnwar_292a szlig_df* target_2316 tau_3c4 tbrk_23b4 tcaron_165
      tcedil_163 tcy_442 tdot_20db telrec_2315 tfr_1d531 there4_2234 therefore_2234 theta_3b8 thetasym_3d1
      thetav_3d1 thickapprox_2248 thicksim_223c thinsp_2009 thkap_2248 thksim_223c thorn_fe* tilde_2dc times_d7*
      timesb_22a0 timesbar_2a31 timesd_2a30 tint_222d toea_2928 top_22a4 topbot_2336 topcir_2af1 topf_1d565
      topfork_2ada tosa_2929 tprime_2034 trade_2122 triangle_25b5 triangledown_25bf triangleleft_25c3
      trianglelefteq_22b4 triangleq_225c triangleright_25b9 trianglerighteq_22b5 tridot_25ec trie_225c triminus_2a3a
      triplus_2a39 trisb_29cd tritime_2a3b trpezium_23e2 tscr_1d4c9 tscy_446 tshcy_45b tstrok_167 twixt_226c
      twoheadleftarrow_219e twoheadrightarrow_21a0 uArr_21d1 uHar_2963 uacute_fa* uarr_2191 ubrcy_45e ubreve_16d
      ucirc_fb* ucy_443 udarr_21c5 udblac_171 udhar_296e ufisht_297e ufr_1d532 ugrave_f9* uharl_21bf uharr_21be
      uhblk_2580 ulcorn_231c ulcorner_231c ulcrop_230f ultri_25f8 umacr_16b uml_a8* uogon_173 uopf_1d566
      uparrow_2191 updownarrow_2195 upharpoonleft_21bf upharpoonright_21be uplus_228e upsi_3c5 upsih_3d2 upsilon_3c5
      upuparrows_21c8 urcorn_231d urcorner_231d urcrop_230e uring_16f urtri_25f9 uscr_1d4ca utdot_22f0 utilde_169
      utri_25b5 utrif_25b4 uuarr_21c8 uuml_fc* uwangle_29a7 vArr_21d5 vBar_2ae8 vBarv_2ae9 vDash_22a8 vangrt_299c
      varepsilon_3f5 varkappa_3f0 varnothing_2205 varphi_3d5 varpi_3d6 varpropto_221d varr_2195 varrho_3f1
      varsigma_3c2 varsubsetneq_228a_fe00 varsubsetneqq_2acb_fe00 varsupsetneq_228b_fe00 varsupsetneqq_2acc_fe00
      vartheta_3d1 vartriangleleft_22b2 vartriangleright_22b3 vcy_432 vdash_22a2 vee_2228 veebar_22bb veeeq_225a
      vellip_22ee verbar_7c vert_7c vfr_1d533 vltri_22b2 vnsub_2282_20d2 vnsup_2283_20d2 vopf_1d567 vprop_221d
      vrtri_22b3 vscr_1d4cb vsubnE_2acb_fe00 vsubne_228a_fe00 vsupnE_2acc_fe00 vsupne_228b_fe00 vzigzag_299a
      wcirc_175 wedbar_2a5f wedge_2227 wedgeq_2259 weierp_2118 wfr_1d534 wopf_1d568 wp_2118 wr_2240 wreath_2240
      wscr_1d4cc xcap_22c2 xcirc_25ef xcup_22c3 xdtri_25bd xfr_1d535 xhArr_27fa xharr_27f7 xi_3be xlArr_27f8
      xlarr_27f5 xmap_27fc xnis_22fb xodot_2a00 xopf_1d569 xoplus_2a01 xotime_2a02 xrArr_27f9 xrarr_27f6 xscr_1d4cd
      xsqcup_2a06 xuplus_2a04 xutri_25b3 xvee_22c1 xwedge_22c0 yacute_fd* yacy_44f ycirc_177 ycy_44b yen_a5*
      yfr_1d536 yicy_457 yopf_1d56a yscr_1d4ce yucy_44e yuml_ff* zacute_17a zcaron_17e zcy_437 zdot_17c zeetrf_2128
      zeta_3b6 zfr_1d537 zhcy_436 zigrarr_21dd zopf_1d56b zscr_1d4cf zwj_200d zwnj_200c
    TABLE
    NAMED = TABLE.to_h { |entry| entry.delete_suffix("*").split("_").then { |name, *codes| [name, codes.map(&:hex).pack("U*").freeze] } }.freeze
    LEGACY = TABLE.filter_map { |entry| [entry[/\A[^_]+/], true] if entry.end_with?("*") }.to_h.freeze
    LEGACY_LENGTHS = LEGACY.keys.map(&:length).minmax.freeze
    REPLACEMENT = "\uFFFD"
    # 0x80..0x9F are C1 controls that browsers read as Windows-1252.
    C1 = (0x80..0x9F).to_h do |code|
      [code, [code].pack("C").force_encoding(Encoding::Windows_1252).encode(Encoding::UTF_8, undef: :replace, replace: [code].pack("U"))]
    end.freeze

    module_function

    def decode(text, attribute: false)
      return text unless text.include?("&")

      text.gsub(/&(?:#(?:[xX](\h+)|(\d+));?|([A-Za-z][A-Za-z0-9]*)([;=])?)/) do |reference|
        if $3
          named($3, $4, attribute) || reference
        else
          numeric($1 || $2, $1 ? 16 : 10)
        end
      end
    end

    def numeric(digits, base)
      significant = digits.sub(/\A0+/, "")
      code = significant.length > 7 ? 0 : significant.to_i(base)
      return REPLACEMENT if code.zero? || code > 0x10FFFF || code.between?(0xD800, 0xDFFF)

      C1[code] || [code].pack("U")
    end

    def named(name, following, attribute)
      return NAMED[name] if following == ";" && NAMED.key?(name)

      length = [name.length, LEGACY_LENGTHS.last].min.downto(LEGACY_LENGTHS.first).find { |size| LEGACY.key?(name[0, size]) }
      return unless length

      rest = name[length..]
      # In attributes `?a=1&copy=2` is a query string, not a reference.
      return if attribute && (!rest.empty? || following == "=")

      "#{NAMED[name[0, length]]}#{rest}#{following}"
    end
  end
end
