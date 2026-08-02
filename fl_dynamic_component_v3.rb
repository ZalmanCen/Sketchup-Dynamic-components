# ================================================================
#  FL CABINET — DYNAMIC COMPONENT v3  (fixes v2 issues)
#  Paste into SketchUp Ruby Console (Dynamic Components extension ON)
#
#  FIXES vs v2:
#  1. Child DC attributes now live on DEFINITIONS ONLY (v2 wrote them to
#     definitions AND instances — that made the DC engine duplicate parts
#     on every option change).
#  2. BASE HEIGHT: z0 = LegH ALWAYS. Legs Yes/No only shows/hides the
#     legs + kickplate — the cabinet body NEVER drops. LegH = height of
#     the base zone from the floor. Height/Depth = carcass only.
#  3. Scale tool DISABLED on the component (scaletool=0) — resize ONLY
#     through Component Options. This stops parts shifting when clicking
#     and dragging handles. (Don't edit geometry inside the component.)
#  4. DEFAULTS PER TYPE with override:
#     NumShlf / NumDrw / NumDev all have a "Default" choice (-1).
#     Default resolves per type: FlShlf->1 shelf, FlDrwArr->3 drawers,
#     FlTray->1 division, everything else 0. Pick a number to override.
#
#  OPTIONS: Width | Depth | Height (carcass) | Type | Legs | LegH |
#           NumShlf | NumDrw | NumDev
# ================================================================

module FlDynamicV3

  MM   = 1.0 / 25.4
  CT   = 16*MM;  CT2 = 32*MM; CTH = 8*MM
  DT   = 18*MM
  REC  = 60*MM;  CLD = 100*MM; LEG = 50*MM
  G15  = 1.5*MM; G3  = 3*MM;   G4  = 4*MM
  W600 = 600*MM
  R40  = 40*MM;  R150= 150*MM; SH10= 10*MM
  B120 = 120*MM; B100= 100*MM

  DEF_W = 900*MM; DEF_H = 770*MM; DEF_D = 570*MM; DEF_LEGH = 100*MM
  DICT  = "dynamic_attributes"

  def self.run
    model = Sketchup.active_model
    model.start_operation("Fl Dynamic v3", true)
    begin
      setup
      build
      model.commit_operation
      UI.messagebox("✓ Fl Dynamic v3 built.\nResize via Component Options only (scale tool disabled).")
    rescue => ex
      model.abort_operation
      UI.messagebox("Error: #{ex.message}\n#{ex.backtrace.first(3).join("\n")}")
    end
  end

  # ----------------------------------------------------------------
  def self.build
    model=Sketchup.active_model; defs=model.definitions
    parent=defs.add("Fl_DCv3"); pe=parent.entities
    mc=mat("000WhiteMel"); md=mat("000ColMel"); ml=mat("Legs"); mat("PVC")

    f  = lambda{|v| v.round(6).to_s}
    z0 = "parent!LegH"   # base height ALWAYS applies, legs or not
    carc_mat='IF(parent!Type="FlSink","PVC","000WhiteMel")'

    w=DEF_W; h=DEF_H; d=DEF_D; lg=DEF_LEGH

    # attributes go on the child DEFINITION ONLY
    add = lambda do |name, x,y,z, lx,ly,lz, fx,fy,fz,flx,fly,flz, material, matf, hid|
      cd=defs.add(name)
      face=cd.entities.add_face([0,0,0],[lx,0,0],[lx,ly,0],[0,ly,0])
      face.reverse! if face.normal.z<0
      face.pushpull(lz)
      cd.entities.grep(Sketchup::Face).each{|fa| fa.material=material; fa.back_material=material}
      inst=pe.add_instance(cd,Geom::Transformation.new([x,y,z]))
      inst.name=name
      lyr=model.layers["0003D"]; inst.layer=lyr if lyr
      s=lambda{|k,v| cd.set_attribute(DICT,k,v)}
      s.call("x",x);     s.call("_x_formula",fx)
      s.call("y",y);     s.call("_y_formula",fy)
      s.call("z",z);     s.call("_z_formula",fz)
      s.call("lenx",lx); s.call("_lenx_formula",flx)
      s.call("leny",ly); s.call("_leny_formula",fly)
      s.call("lenz",lz); s.call("_lenz_formula",flz)
      if matf; s.call("material","000WhiteMel"); s.call("_material_formula",matf); end
      if hid;  s.call("hidden",0.0);             s.call("_hidden_formula",hid);   end
      inst
    end

    # ── Bottom (recessed 40 on Veg/Gas) ──────────────────────────
    rec_y='IF(OR(parent!Type="FlVeg",parent!Type="FlGas"),'+f[R40]+',0)'
    add.call("v3_Bot",0,0,lg, w,d,CT,
      "0",rec_y,z0,
      "parent!LenX","parent!LenY-"+rec_y,f[CT], mc,carc_mat,nil)

    # ── Ends ─────────────────────────────────────────────────────
    add.call("v3_EndL",0,0,lg+CT, CT,d,h-CT,
      "0","0",z0+"+"+f[CT],
      f[CT],"parent!LenY","parent!LenZ-#{f[CT]}", mc,carc_mat,nil)
    add.call("v3_EndR",w-CT,0,lg+CT, CT,d,h-CT,
      "parent!LenX-#{f[CT]}","0",z0+"+"+f[CT],
      f[CT],"parent!LenY","parent!LenZ-#{f[CT]}", mc,carc_mat,nil)

    # ── Back / sink cleats ───────────────────────────────────────
    add.call("v3_Back",CT,d-CT,lg+CT, w-2*CT,CT,h-2*CT,
      f[CT],"parent!LenY-#{f[CT]}",z0+"+"+f[CT],
      "parent!LenX-#{f[CT2]}",f[CT],"parent!LenZ-#{f[CT2]}",
      mc,carc_mat,'IF(parent!Type="FlSink",1,0)')
    add.call("v3_BackBot",CT,d-CT,lg+CT, w-2*CT,CT,B120,
      f[CT],"parent!LenY-#{f[CT]}",z0+"+"+f[CT],
      "parent!LenX-#{f[CT2]}",f[CT],f[B120],
      mc,carc_mat,'IF(parent!Type="FlSink",0,1)')
    add.call("v3_BackTop",CT,d-CT,lg+h-CT-B100, w-2*CT,CT,B100,
      f[CT],"parent!LenY-#{f[CT]}",z0+"+parent!LenZ-#{f[CT+B100]}",
      "parent!LenX-#{f[CT2]}",f[CT],f[B100],
      mc,carc_mat,'IF(parent!Type="FlSink",0,1)')

    # ── Top cleats ───────────────────────────────────────────────
    add.call("v3_TopCltF",CT,0,lg+h-CT, w-2*CT,CLD,CT,
      f[CT],"0",z0+"+parent!LenZ-#{f[CT]}",
      "parent!LenX-#{f[CT2]}",f[CLD],f[CT], mc,carc_mat,nil)
    add.call("v3_TopCltB",CT,d-CLD,lg+h-CT, w-2*CT,CLD,CT,
      f[CT],"parent!LenY-#{f[CLD]}",z0+"+parent!LenZ-#{f[CT]}",
      "parent!LenX-#{f[CT2]}",f[CLD],f[CT], mc,carc_mat,nil)

    # ── Shelves x4: use computed parent!ShlfN ────────────────────
    (1..4).each do |k|
      shz=z0+"+"+f[CT]+"+(parent!LenZ-#{f[CT2]})*#{k}/(parent!ShlfN+1)-#{f[CTH]}"
      add.call("v3_Shlf#{k}",CT,SH10,lg+CT+(h-2*CT)*k/5.0, w-2*CT,d-CT-SH10,CT,
        f[CT],f[SH10],shz,
        "parent!LenX-#{f[CT2]}","parent!LenY-#{f[CT+SH10]}",f[CT],
        mc,carc_mat,"IF(parent!ShlfN>=#{k},0,1)")
    end

    # ── Divisions x3: computed parent!DevN ───────────────────────
    (1..3).each do |k|
      dvx=f[CT]+"+(parent!LenX-#{f[CT2]})*#{k}/(parent!DevN+1)-#{f[CTH]}"
      add.call("v3_Dev#{k}",CT+(w-2*CT)*k/4.0,R150,lg+CT, CT,d-CT-R150,h-2*CT,
        dvx,f[R150],z0+"+"+f[CT],
        f[CT],"parent!LenY-#{f[CT+R150]}","parent!LenZ-#{f[CT2]}",
        mc,carc_mat,"IF(parent!DevN>=#{k},0,1)")
    end

    # ── Doors (hide on FlDrwArr; 1 vs 2 by width) ────────────────
    add.call("v3_Door1",G15,-DT,lg, w-2*G15,DT,h-G4,
      f[G15],"-#{f[DT]}",z0,
      "parent!LenX-#{f[2*G15]}",f[DT],"parent!LenZ-#{f[G4]}",
      md,nil,'IF(OR(parent!LenX>'+f[W600]+',parent!DrwN>0),1,0)')
    add.call("v3_DoorL",G15,-DT,lg, w/2-G3,DT,h-G4,
      f[G15],"-#{f[DT]}",z0,
      "parent!LenX/2-#{f[G3]}",f[DT],"parent!LenZ-#{f[G4]}",
      md,nil,'IF(OR(parent!LenX<='+f[W600]+',parent!DrwN>0),1,0)')
    add.call("v3_DoorR",w/2+G15,-DT,lg, w/2-G3,DT,h-G4,
      "parent!LenX/2+#{f[G15]}","-#{f[DT]}",z0,
      "parent!LenX/2-#{f[G3]}",f[DT],"parent!LenZ-#{f[G4]}",
      md,nil,'IF(OR(parent!LenX<='+f[W600]+',parent!DrwN>0),1,0)')

    # ── Drawer fronts x5: computed parent!DrwN (equal split) ────
    fh="(parent!LenZ-#{f[G3]}*(parent!DrwN-1)-#{f[G4]})/parent!DrwN"
    (1..5).each do |k|
      dz=z0+"+(#{fh}+#{f[G3]})*#{k-1}"
      add.call("v3_Drw#{k}",G15,-DT,lg+(h/5.0)*(k-1), w-2*G15,DT,h/5.0-G3,
        f[G15],"-#{f[DT]}",dz,
        "parent!LenX-#{f[2*G15]}",f[DT],fh,
        md,nil,"IF(parent!DrwN>=#{k},0,1)")
    end

    # ── Kp + legs: visibility only (base height stays) ──────────
    add.call("v3_Kp",0,REC,0, w,CT,lg,
      "0",f[REC],"0","parent!LenX",f[CT],"parent!LegH",
      md,nil,"IF(parent!Legs=0,1,0)")
    yf=REC+CT
    [["v3_LegLF","0",f[yf]],
     ["v3_LegRF","parent!LenX-#{f[LEG]}",f[yf]],
     ["v3_LegLB","0","parent!LenY-#{f[REC]}"],
     ["v3_LegRB","parent!LenX-#{f[LEG]}","parent!LenY-#{f[REC]}"]].each do |nm,fx,fy|
      add.call(nm,0,0,0, LEG,LEG,lg,
        fx,fy,"0",f[LEG],f[LEG],"parent!LegH",
        ml,nil,"IF(parent!Legs=0,1,0)")
    end

    # ── 2D plan (0002D) ──────────────────────────────────────────
    plan=defs.add("v3_Plan2D")
    pf=plan.entities.add_face([0,0,0],[w,0,0],[w,d,0],[0,d,0])
    pf.reverse! if pf.normal.z<0
    pinst=pe.add_instance(plan,Geom::Transformation.new)
    pinst.name="v3_Plan2D"
    l2=model.layers["0002D"]; pinst.layer=l2 if l2
    plan.set_attribute(DICT,"x",0);    plan.set_attribute(DICT,"_x_formula","0")
    plan.set_attribute(DICT,"y",0);    plan.set_attribute(DICT,"_y_formula","0")
    plan.set_attribute(DICT,"z",0);    plan.set_attribute(DICT,"_z_formula","0")
    plan.set_attribute(DICT,"lenx",w); plan.set_attribute(DICT,"_lenx_formula","parent!LenX")
    plan.set_attribute(DICT,"leny",d); plan.set_attribute(DICT,"_leny_formula","parent!LenY")

    # ── Parent options ───────────────────────────────────────────
    ps=lambda{|k,v| parent.set_attribute(DICT,k,v)}
    ps.call("lenx",DEF_W); ps.call("_lenx_label","Width");  ps.call("_lenx_access","TEXTBOX"); ps.call("_lenx_units","CENTIMETERS")
    ps.call("leny",DEF_D); ps.call("_leny_label","Depth");  ps.call("_leny_access","TEXTBOX"); ps.call("_leny_units","CENTIMETERS")
    ps.call("lenz",DEF_H); ps.call("_lenz_label","Height"); ps.call("_lenz_access","TEXTBOX"); ps.call("_lenz_units","CENTIMETERS")

    ps.call("type","Fl"); ps.call("_type_label","Type"); ps.call("_type_access","LIST")
    ps.call("_type_options","Fl=Fl&FlShlf=FlShlf&FlDrwArr=FlDrwArr&FlTray=FlTray&FlVeg=FlVeg&FlGas=FlGas&FlSpice=FlSpice&FlSink=FlSink")

    ps.call("legs",1.0); ps.call("_legs_label","Legs"); ps.call("_legs_access","LIST")
    ps.call("_legs_options","Yes=1&No=0")

    ps.call("legh",DEF_LEGH); ps.call("_legh_label","LegH (base height)")
    ps.call("_legh_access","TEXTBOX"); ps.call("_legh_units","CENTIMETERS")

    # user pick lists with "Default" = -1
    ps.call("numshlf",-1.0); ps.call("_numshlf_label","NumShlf"); ps.call("_numshlf_access","LIST")
    ps.call("_numshlf_options","Default=-1&0=0&1=1&2=2&3=3&4=4")
    ps.call("numdrw",-1.0);  ps.call("_numdrw_label","NumDrw");  ps.call("_numdrw_access","LIST")
    ps.call("_numdrw_options","Default=-1&1=1&2=2&3=3&4=4&5=5")
    ps.call("numdev",-1.0);  ps.call("_numdev_label","NumDev");  ps.call("_numdev_access","LIST")
    ps.call("_numdev_options","Default=-1&0=0&1=1&2=2&3=3")

    # computed effective counts: type defaults unless overridden
    ps.call("shlfn",1.0)
    ps.call("_shlfn_formula",'IF(numshlf<0,IF(OR(type="Fl",type="FlShlf"),1,0),numshlf)')
    ps.call("drwn",0.0)
    ps.call("_drwn_formula",'IF(type="FlDrwArr",IF(numdrw<0,3,numdrw),0)')
    ps.call("devn",0.0)
    ps.call("_devn_formula",'IF(type="FlTray",IF(numdev<0,1,numdev),0)')

    # disable scale tool handles — Options-only resizing
    ps.call("scaletool",0.0)

    main=model.active_entities.add_instance(parent,Geom::Transformation.new)
    main.name="Fl_DCv3#1"
    # parent instance needs its own editable values
    %w[lenx leny lenz type legs legh numshlf numdrw numdev shlfn drwn devn].each{|k|
      main.set_attribute(DICT,k,parent.get_attribute(DICT,k))}

    if defined?($dc_observers) && $dc_observers
      $dc_observers.get_latest_class.redraw_with_undo(main)
    end
  end

  # ----------------------------------------------------------------
  def self.mat(name)
    mats=Sketchup.active_model.materials; return mats[name] if mats[name]
    m=mats.add(name)
    m.color=case name
            when "000WhiteMel" then Sketchup::Color.new(245,245,240)
            when "000ColMel"   then Sketchup::Color.new(210,200,185)
            when "PVC"         then Sketchup::Color.new(200,200,210)
            when "Legs"        then Sketchup::Color.new(110,110,115)
            else                    Sketchup::Color.new(200,200,200)
            end; m
  end

  def self.setup
    Sketchup.active_model.rendering_options["InactiveHidden"]=true
    l=Sketchup.active_model.layers
    %w[0003D 0002D].each{|t| l[t]||l.add(t)}
  end

end

FlDynamicV3.run
