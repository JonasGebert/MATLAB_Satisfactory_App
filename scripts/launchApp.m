% LAUNCHAPP  Startet die App. Setzt vorher die Pfade.
run(fullfile(fileparts(mfilename("fullpath")), "startup.m"));
app = satisfactory.ui.MainWindow(); %#ok<NASGU>
