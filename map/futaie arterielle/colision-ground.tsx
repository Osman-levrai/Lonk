<?xml version="1.0" encoding="UTF-8"?>
<tileset version="1.10" tiledversion="1.11.2" name="colision-ground" tilewidth="65" tileheight="100" tilecount="34" columns="34">
 <image source="colision-ground.aseprite" width="2210" height="100"/>
 <tile id="1">
  <properties>
   <property name="volant" type="float" value="0.2"/>
  </properties>
  <objectgroup draworder="index" id="2">
   <object id="1" x="4.54359" y="8.8199" width="53.4539" height="87.1299"/>
  </objectgroup>
 </tile>
 <tile id="2">
  <properties>
   <property name="volant" type="float" value="0.8"/>
  </properties>
  <objectgroup draworder="index" id="2">
   <object id="1" x="4.81086" y="1.06908" width="53.7212" height="94.0789"/>
  </objectgroup>
 </tile>
 <tile id="3">
  <properties>
   <property name="volant" type="float" value="0.8"/>
  </properties>
  <objectgroup draworder="index" id="3">
   <object id="2" x="4.00905" y="16.0362" width="57.9975" height="83.6554"/>
  </objectgroup>
 </tile>
 <tile id="4">
  <properties>
   <property name="arena_rule" value="hide"/>
   <property name="tilt_angle" type="float" value="90"/>
   <property name="tilt_mode" value="billboard"/>
  </properties>
  <objectgroup draworder="index" id="2">
   <object id="1" x="9" y="53" width="48" height="41"/>
  </objectgroup>
  <animation>
   <frame tileid="4" duration="120"/>
   <frame tileid="5" duration="120"/>
   <frame tileid="6" duration="120"/>
   <frame tileid="7" duration="120"/>
   <frame tileid="8" duration="120"/>
   <frame tileid="9" duration="120"/>
   <frame tileid="10" duration="120"/>
   <frame tileid="11" duration="120"/>
   <frame tileid="12" duration="120"/>
  </animation>
 </tile>
 <tile id="5">
  <objectgroup draworder="index" id="2">
   <object id="1" x="14.5" y="59" width="43.5" height="37.5"/>
  </objectgroup>
 </tile>
 <tile id="6">
  <objectgroup draworder="index" id="2">
   <object id="1" x="0" y="53.5" width="64.5" height="40.5"/>
  </objectgroup>
 </tile>
 <tile id="7">
  <objectgroup draworder="index" id="2">
   <object id="1" x="8.5" y="62.5" width="49.5" height="30.5"/>
  </objectgroup>
 </tile>
 <tile id="8">
  <objectgroup draworder="index" id="2">
   <object id="1" x="9" y="44.5" width="45" height="31"/>
  </objectgroup>
 </tile>
 <tile id="9">
  <objectgroup draworder="index" id="2">
   <object id="1" x="8.5" y="55.5" width="47" height="31.5"/>
  </objectgroup>
 </tile>
 <tile id="10">
  <objectgroup draworder="index" id="2">
   <object id="1" x="5" y="36.5" width="57.5" height="51.5"/>
  </objectgroup>
 </tile>
 <tile id="13">
  <properties>
   <property name="arena_rule" value="hide"/>
   <property name="tilt_angle" type="float" value="90"/>
   <property name="tilt_mode" value="billboard"/>
  </properties>
  <objectgroup draworder="index" id="3">
   <object id="2" x="7.48355" y="49.1776" width="52.6521" height="39.2887"/>
  </objectgroup>
  <animation>
   <frame tileid="13" duration="120"/>
   <frame tileid="14" duration="120"/>
   <frame tileid="15" duration="120"/>
   <frame tileid="16" duration="120"/>
   <frame tileid="17" duration="120"/>
   <frame tileid="18" duration="120"/>
   <frame tileid="19" duration="120"/>
   <frame tileid="20" duration="120"/>
  </animation>
 </tile>
 <tile id="24">
  <animation>
   <frame tileid="24" duration="120"/>
   <frame tileid="25" duration="120"/>
   <frame tileid="26" duration="120"/>
   <frame tileid="27" duration="120"/>
   <frame tileid="28" duration="120"/>
   <frame tileid="29" duration="120"/>
   <frame tileid="30" duration="120"/>
   <frame tileid="31" duration="120"/>
  </animation>
 </tile>
</tileset>
