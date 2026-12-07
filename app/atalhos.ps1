param($dest)
$w=New-Object -ComObject WScript.Shell;$d=[Environment]::GetFolderPath("Desktop");$ico="$dest\icone.ico"
@{"NFC-e RMC"="nfce.bat";"Cadastro de Produtos"="cadprodutos.bat";"Orcamentos RMC"="orcamentos.bat";"Cupom Fiscal"="cupom.bat";"Ordens de Servico"="os.bat";"Contas a Receber"="contas.bat";"Agente TEF 4.1.8"="agente.bat"}.GetEnumerator()|ForEach-Object{$s=$w.CreateShortcut("$d\$($_.Key).lnk");$s.TargetPath="$dest\$($_.Value)";$s.WorkingDirectory=$dest;$s.IconLocation=$ico;$s.WindowStyle=7;$s.Save()}
