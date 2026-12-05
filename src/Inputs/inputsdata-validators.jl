# SCHEMA --------------------------------------------------------------------------------------

const INPUTS_SCHEMA = [FieldRule("path", String), FieldRule("files", Dict{String,Any})]

const INPUT_FILES_SCHEMA = [FieldRule("scenarios", String), FieldRule("system", String)]
