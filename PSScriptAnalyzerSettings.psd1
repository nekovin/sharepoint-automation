@{
    # https://learn.microsoft.com/powershell/utility-modules/psscriptanalyzer/rules/readme
    Severity = @('Error', 'Warning')

    ExcludeRules = @(
        # Interactive helper status output is intentional; not a hosting concern.
        'PSAvoidUsingWriteHost'
    )
}
