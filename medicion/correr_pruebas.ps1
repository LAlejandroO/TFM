
# Parámetros de ejecución
param(
    [string]$Escenario = "E1",
    [string]$Herramienta = "AMBAS",
    [int]$Corridas = 6,
    [int]$Espera = 60,
    [switch]$SoloResumen
)
 
# Configuración de directorios y herramientas
$HopDir      = "C:\hop\hop"
$Workflow    = "C:\tfm\hop\workflows\workflowscompleto.hwf"
$HopProyecto = "tfm_etl_elt"
$DbtExe      = "C:\tfm\dbt-env\Scripts\dbt.exe"
$DbtProyecto = "C:\tfm\tfm_elt_modelos\tfm_elt"
$ServicioPG  = "postgresql-x64-17"
$Salida      = "C:\tfm\medicion\automatica"
$CtrCPU      = "\Procesador(_Total)\% de tiempo de procesador"
$CtrMem      = "\Memoria\MBytes disponibles"
 
# Esquemas correspondientes a cada escenario
$Esquemas = @{
    "E1" = "crudo_e1"
    "E2" = "crudo_e2"
    "E3" = "crudo"
    "E4" = "crudo_e4"
}
 
# Orden alternado para evitar que una herramienta empiece siempre
$Orden = @{
    "E1" = @("ETL", "ELT")
    "E2" = @("ELT", "ETL")
    "E3" = @("ETL", "ELT")
    "E4" = @("ELT", "ETL")
}
 
$Cul = [Globalization.CultureInfo]::CurrentCulture
 
function Num($x) {
    if ($null -eq $x) { return "" }
    return ([double]$x).ToString("0.##", $Cul)
}
 
function Leer($s) {
    if ([string]::IsNullOrEmpty($s)) { return $null }
    return [double]::Parse($s, $Cul)
}
 
function Mediana($v) {
    $s = @($v | Sort-Object)
    $c = $s.Count
 
    if ($c -eq 0) { return $null }
 
    if ($c % 2 -eq 1) {
        return $s[[int][math]::Floor($c / 2)]
    }
 
    return ($s[$c / 2 - 1] + $s[$c / 2]) / 2
}
 
# Preparación de archivos de resultados
New-Item -ItemType Directory -Force -Path $Salida | Out-Null
 
$Resumen  = Join-Path $Salida "resumen_corridas.csv"
$Medianas = Join-Path $Salida "medianas.csv"
 
# Función para calcular las medianas y la dispersión
function CalcularMedianas {
    if (-not (Test-Path $Resumen)) {
        Write-Host "Todavía no hay corridas en $Resumen"
        return
    }
 
    $filas = Import-Csv $Resumen -UseCulture |
        Where-Object {
            $_.calentamiento -eq "NO" -and $_.estado -eq "OK"
        }
 
    $out = @()
 
    foreach ($g in ($filas | Group-Object escenario, herramienta)) {
 
        # Si un escenario se repitió, se usa solo el último lote
        $ultimo = ($g.Group | Sort-Object lote | Select-Object -Last 1).lote
        $f = @($g.Group | Where-Object { $_.lote -eq $ultimo })
 
        $t = @($f | ForEach-Object { Leer $_.segundos })
        $prom = ($t | Measure-Object -Average).Average
 
        $cv = $null
 
        if ($t.Count -gt 1 -and $prom -gt 0) {
            $suma = 0
 
            foreach ($x in $t) {
                $suma += [math]::Pow($x - $prom, 2)
            }
 
            $cv = [math]::Sqrt($suma / ($t.Count - 1)) / $prom * 100
        }
 
        $out += [pscustomobject]@{
            escenario      = $f[0].escenario
            herramienta    = $f[0].herramienta
            corridas       = $t.Count
            mediana_s      = Num (Mediana $t)
            minimo_s       = Num (($t | Measure-Object -Minimum).Minimum)
            maximo_s       = Num (($t | Measure-Object -Maximum).Maximum)
            cv_pct         = Num $cv
            estable        = $(if ($null -ne $cv -and $cv -le 10) { "SI" } else { "REVISAR" })
            cpu_media_pct  = Num (Mediana @($f | ForEach-Object { Leer $_.cpu_media_pct }))
            cpu_max_pct    = Num (Mediana @($f | ForEach-Object { Leer $_.cpu_max_pct }))
            mem_usada_mb   = Num (Mediana @($f | ForEach-Object { Leer $_.mem_usada_mb }))
        }
    }
 
    $out = $out | Sort-Object escenario, herramienta
 
    $out | Export-Csv $Medianas -NoTypeInformation -UseCulture -Encoding UTF8
    $out | Format-Table -AutoSize
 
    Write-Host "Medianas guardadas en $Medianas" -ForegroundColor Green
}
 
# Si solo se solicita el resumen, no se ejecutan nuevas pruebas
if ($SoloResumen) {
    CalcularMedianas
    exit
}
 
# Selección de escenarios
if ($Escenario -eq "TODOS") {
    $lista = @("E1", "E2", "E3", "E4")
} else {
    $lista = @($Escenario.ToUpper())
}
 
foreach ($e in $lista) {
    if (-not $Esquemas.ContainsKey($e)) {
        Write-Host "Escenario no válido: $e" -ForegroundColor Red
        exit
    }
}
 
# Función para medir una ejecución
function MedirCorrida($esc, $herr, $n, $lote) {
    $esquema = $Esquemas[$esc]
    $nombre  = "{0}_{1}_{2}" -f $esc, $herr, $n
    $log     = Join-Path $Salida "$nombre.log"
    $errlog  = Join-Path $Salida "$nombre.err.log"
 
    if ($herr -eq "ETL") {
        $exe    = Join-Path $HopDir "hop-run.bat"
        $argu   = "-j $HopProyecto -r local -f `"$Workflow`" -p `"ESQUEMA_ORIGEN=$esquema,ESQUEMA_DESTINO=destino_etl`" -l Basic"
        $dir    = $HopDir
        $patron = "duration"
    } else {
        $exe    = $DbtExe
        $argu   = "run --no-use-colors --vars `"{esquema_crudo: $esquema}`""
        $dir    = $DbtProyecto
        $patron = "OK created|Finished running|ERROR"
    }
 
    # Registro inicial de memoria y hora
    $memIni = (Get-Counter -Counter $CtrMem).CounterSamples[0].CookedValue
    $inicio = Get-Date
 
    # Ejecución de la herramienta
    $p = Start-Process -FilePath $exe -ArgumentList $argu `
        -WorkingDirectory $dir `
        -RedirectStandardOutput $log `
        -RedirectStandardError $errlog `
        -NoNewWindow -PassThru
 
    $null = $p.Handle
 
    # Captura de CPU y memoria durante la ejecución
    $muestras = New-Object System.Collections.ArrayList
 
    while (-not $p.HasExited) {
        try {
            $s = Get-Counter -Counter @($CtrCPU, $CtrMem) `
                -SampleInterval 1 -MaxSamples 1 -ErrorAction Stop
 
            [void]$muestras.Add([pscustomobject]@{
                momento   = Get-Date
                cpu_pct   = $s.CounterSamples[0].CookedValue
                mem_libre = $s.CounterSamples[1].CookedValue
            })
        } catch {
            Start-Sleep -Milliseconds 300
        }
    }
 
    $p.WaitForExit()
 
    $fin = $p.ExitTime
    if ($null -eq $fin) { $fin = Get-Date }
 
    $seg = ($fin - $inicio).TotalSeconds
 
    # Solo se consideran muestras dentro de la ejecución
    $ok = @($muestras | Where-Object {
        $_.momento -le $fin.AddSeconds(0.5)
    })
 
    if ($ok.Count -eq 0) {
        $ok = @($muestras)
    }
 
    $cpuMed = ($ok | Measure-Object cpu_pct -Average).Average
    $cpuMax = ($ok | Measure-Object cpu_pct -Maximum).Maximum
    $memMin = ($ok | Measure-Object mem_libre -Minimum).Minimum
 
    if ($null -eq $memMin) {
        $memMin = $memIni
    }
 
    # Guardado de las muestras de recursos
    $ok |
        Select-Object `
            @{n='hora';e={$_.momento.ToString("HH:mm:ss")}},
            @{n='cpu_pct';e={Num $_.cpu_pct}},
            @{n='mem_libre_mb';e={Num $_.mem_libre}} |
        Export-Csv (Join-Path $Salida "$nombre.recursos.csv") `
            -NoTypeInformation -UseCulture -Encoding UTF8
 
    # Extracción de mensajes relevantes del log
    Select-String -Path $log -Pattern $patron |
        ForEach-Object { $_.Line.Trim() } |
        Out-File (Join-Path $Salida "$nombre.tareas.txt") -Encoding UTF8
 
    # Comprobación del resultado de la ejecución
    $estado = "OK"
 
    if ($p.ExitCode -ne 0) {
        $estado = "ERROR"
    }
 
    if (Select-String -Path $log -Pattern "Completed with error|ERROR=[1-9]" -Quiet) {
        $estado = "ERROR"
    }
 
    # Resultado de la corrida
    return [pscustomobject]@{
        lote          = $lote
        escenario     = $esc
        herramienta   = $herr
        corrida       = $n
        calentamiento = $(if ($n -eq 1) { "SI" } else { "NO" })
        inicio        = $inicio.ToString("yyyy-MM-dd HH:mm:ss")
        fin           = $fin.ToString("yyyy-MM-dd HH:mm:ss")
        segundos      = Num $seg
        cpu_media_pct = Num $cpuMed
        cpu_max_pct   = Num $cpuMax
        mem_inicio_mb = Num $memIni
        mem_min_mb    = Num $memMin
        mem_usada_mb  = Num ([math]::Max(0, $memIni - $memMin))
        muestras      = $ok.Count
        estado        = $estado
        log           = $log
    }
}
 
# Recorrido principal de escenarios y herramientas
$t0 = Get-Date
 
foreach ($esc in $lista) {
    foreach ($herr in $Orden[$esc]) {
 
        if ($Herramienta -ne "AMBAS" -and $herr -ne $Herramienta.ToUpper()) {
            continue
        }
 
        $lote = Get-Date -Format "yyyyMMdd_HHmmss"
 
        Write-Host ""
        Write-Host "=== $esc / $herr : reiniciando PostgreSQL ===" -ForegroundColor Cyan
 
        Restart-Service $ServicioPG -Force -ErrorAction Stop
        Start-Sleep -Seconds 15
 
        for ($n = 1; $n -le $Corridas; $n++) {
 
            $txt = "calentamiento"
            if ($n -gt 1) { $txt = "medida" }
 
            Write-Host (
                "[{0}] {1} {2} corrida {3} de {4} ({5})..." -f
                (Get-Date -Format "HH:mm:ss"), $esc, $herr, $n, $Corridas, $txt
            )
 
            $r = MedirCorrida $esc $herr $n $lote
 
            $r | Export-Csv $Resumen -Append -NoTypeInformation -UseCulture -Encoding UTF8
 
            Write-Host (
                "      {0} s | CPU media {1}% | memoria usada {2} MB | {3}" -f
                $r.segundos, $r.cpu_media_pct, $r.mem_usada_mb, $r.estado
            )
 
            if ($r.estado -ne "OK") {
                Write-Host "La corrida falló. Revisa $($r.log). Se detiene el script." -ForegroundColor Red
                exit
            }
 
            if ($n -lt $Corridas) {
                Start-Sleep -Seconds $Espera
            }
        }
 
        Start-Sleep -Seconds $Espera
    }
}
 
Write-Host ""
Write-Host (
    "Terminado en {0:N0} minutos." -f ((Get-Date) - $t0).TotalMinutes
) -ForegroundColor Green
 
CalcularMedianas
