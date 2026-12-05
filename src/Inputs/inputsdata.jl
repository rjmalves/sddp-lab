# CLASS InputsData -----------------------------------------------------------------------

function InputsData(d::Dict{String,Any})
    label = "inputs"
    assert_keys(d, INPUTS_SCHEMA; label)
    assert_types!(d, INPUTS_SCHEMA; label)
    files_d = d["files"]
    assert_keys(files_d, INPUT_FILES_SCHEMA; label = "files")
    assert_types!(files_d, INPUT_FILES_SCHEMA; label = "files")
    __validate_directory!(d["path"])
    files = cd(d["path"]) do
        InputModule[ScenariosData(files_d["scenarios"]), SystemData(files_d["system"])]
    end
    return InputsData(d["path"], files)
end
