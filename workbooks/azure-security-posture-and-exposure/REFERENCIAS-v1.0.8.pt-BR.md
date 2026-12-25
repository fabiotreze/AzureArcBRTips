# Referências e exemplos — Postura 1.0.8 (PT-BR)

Material histórico da versão 1.0.8; abrir o anexo não executa consultas. Os exemplos não são as consultas atuais. Use o [guia](README.pt-BR.md), a consulta nativa do painel e o [histórico](CHANGELOG.md) para conferir filtros, janelas e campos atuais.

## ideal-fontes

### Ideal × fonte no Microsoft Learn

Uma linha por texto “(ideal: …)” dos cabeçalhos de coluna; fontes verificadas em 2026-12-20. A frase sobre o ideal está no aviso do topo da Visão geral.

| Cabeçalho | Fonte no Microsoft Learn |
|---|---|
| Acesso anônimo (ideal: Bloqueado) | [Storage: impedir acesso anônimo de leitura](https://learn.microsoft.com/azure/storage/blobs/anonymous-read-access-prevent) |
| Acesso público (ideal: Disabled) | [MCSB v1 NS-2](https://learn.microsoft.com/security/benchmark/azure/mcsb-network-security#ns-2-secure-cloud-native-services-with-network-controls) |
| Acesso público (ideal: Privado) | [MCSB v1 NS-2](https://learn.microsoft.com/security/benchmark/azure/mcsb-network-security#ns-2-secure-cloud-native-services-with-network-controls) |
| Agente Azure Monitor (ideal: Instalado) | [Migrar para o Azure Monitor Agent](https://learn.microsoft.com/azure/azure-monitor/agents/azure-monitor-agent-migration) |
| Amplitude (ideal: Recurso) | [Boas práticas do Azure RBAC](https://learn.microsoft.com/azure/role-based-access-control/best-practices#limit-privileged-administrator-role-assignments) |
| Autenticação local (ideal: Desligada) | [MCSB v1 IM-1](https://learn.microsoft.com/security/benchmark/azure/mcsb-identity-management#im-1-use-centralized-identity-and-authentication-system) |
| Autenticação local (ideal: Off) | [MCSB v1 IM-1](https://learn.microsoft.com/security/benchmark/azure/mcsb-identity-management#im-1-use-centralized-identity-and-authentication-system) |
| Azure Policy (ideal: Habilitado) | [Well-Architected: AKS (segurança)](https://learn.microsoft.com/azure/well-architected/service-guides/azure-kubernetes-service#security) |
| Azure Policy (ideal: Sim) | [Well-Architected: AKS (segurança)](https://learn.microsoft.com/azure/well-architected/service-guides/azure-kubernetes-service#security) |
| Consulta pública (ideal: Disabled, com Private Link/AMPLS) | [Azure Monitor: boas práticas de segurança](https://learn.microsoft.com/azure/azure-monitor/fundamentals/best-practices-security) |
| Criptografia no host (ideal: Sim) | [Opções de criptografia de disco](https://learn.microsoft.com/azure/virtual-machines/disk-encryption-overview) |
| Dono (ideal: com marca) | [CAF: marcas de recursos](https://learn.microsoft.com/azure/cloud-adoption-framework/ready/azure-best-practices/resource-tagging) |
| Exclusão reversível (ideal: AlwaysON ou Enabled) | [Azure Backup: exclusão reversível por padrão](https://learn.microsoft.com/azure/backup/secure-by-default) |
| Exclusão reversível (ideal: Sim) | [Key Vault: exclusão reversível](https://learn.microsoft.com/azure/key-vault/general/soft-delete-overview) |
| HTTPS obrigatório (ideal: Sim) | [Storage: exigir secure transfer (HTTPS)](https://learn.microsoft.com/azure/storage/common/storage-require-secure-transfer) |
| Identidade gerenciada (ideal: habilitada) | [MCSB v1 IM-3](https://learn.microsoft.com/security/benchmark/azure/mcsb-identity-management#im-3-manage-application-identities-securely-and-automatically) |
| Ingestão pública (ideal: Disabled, com Private Link/AMPLS) | [Azure Monitor: boas práticas de segurança](https://learn.microsoft.com/azure/azure-monitor/fundamentals/best-practices-security) |
| IPs autorizados na API (ideal: definidos, se a API for pública) | [AKS: intervalos de IP autorizados](https://learn.microsoft.com/azure/aks/api-server-authorized-ip-ranges) |
| Plano (ideal: Standard) | [Defender for Cloud: habilitar com PowerShell (PricingTier Standard)](https://learn.microsoft.com/azure/defender-for-cloud/powershell-onboarding) |
| Plano DDoS (ideal: DDoS Network Protection nas VNets com recursos públicos) | [MCSB v1 NS-5](https://learn.microsoft.com/security/benchmark/azure/mcsb-network-security#ns-5-deploy-ddos-protection) |
| Pontos de extremidade privados (ideal: 1 ou mais) | [MCSB v1 NS-2](https://learn.microsoft.com/security/benchmark/azure/mcsb-network-security#ns-2-secure-cloud-native-services-with-network-controls) |
| Pontos de extremidade privados aprovados (ideal: 1 ou mais) | [MCSB v1 NS-2](https://learn.microsoft.com/security/benchmark/azure/mcsb-network-security#ns-2-secure-cloud-native-services-with-network-controls) |
| Pontos de extremidade privados aprovados (status Approved; ideal: 1 ou mais) | [MCSB v1 NS-2](https://learn.microsoft.com/security/benchmark/azure/mcsb-network-security#ns-2-secure-cloud-native-services-with-network-controls) |
| Porta sem TLS · Redis (ideal: Desligada) | [Redis: portas de acesso](https://learn.microsoft.com/azure/azure-cache-for-redis/cache-configure#access-ports) |
| Pull anônimo (ideal: Desligado) | [ACR: pull anônimo](https://learn.microsoft.com/azure/container-registry/anonymous-pull-access) |
| RBAC do Azure (ideal: Sim) | [AKS: autorização do cluster](https://learn.microsoft.com/azure/aks/concepts-cluster-authorization) |
| Rede pública (ideal: desabilitada ou restrita) | [MCSB v1 NS-2](https://learn.microsoft.com/security/benchmark/azure/mcsb-network-security#ns-2-secure-cloud-native-services-with-network-controls) |
| Rede pública (ideal: Desabilitada) | [MCSB v1 NS-2](https://learn.microsoft.com/security/benchmark/azure/mcsb-network-security#ns-2-secure-cloud-native-services-with-network-controls) |
| Rede pública (ideal: Disabled) | [MCSB v1 NS-2](https://learn.microsoft.com/security/benchmark/azure/mcsb-network-security#ns-2-secure-cloud-native-services-with-network-controls) |
| Redundância (ideal: GRS/GZRS se crítico) | [Storage: redundância](https://learn.microsoft.com/azure/storage/common/storage-redundancy) |
| Redundância (ideal: ZRS no mínimo; GRS com Cross Region Restore se crítico) | referência do projeto — sem valor publicado no Learn |
| Regras de coleta (ideal: 1 ou mais) | [Azure Monitor Agent: visão geral (DCR)](https://learn.microsoft.com/azure/azure-monitor/agents/azure-monitor-agent-overview) |
| SAS = chave local (ideal: Desligado) | [Service Bus: desabilitar autenticação local](https://learn.microsoft.com/azure/service-bus-messaging/disable-local-authentication) |
| Secure Boot (ideal: ligado) | [Trusted Launch](https://learn.microsoft.com/azure/virtual-machines/trusted-launch) |
| Secure Boot (ideal: Sim) | [Trusted Launch](https://learn.microsoft.com/azure/virtual-machines/trusted-launch) |
| Sensor do Defender (ideal: Habilitado) | [Defender for Containers: arquitetura](https://learn.microsoft.com/azure/defender-for-cloud/defender-for-containers-architecture) |
| SFTP (ideal: Desligado se não for usado) | [Storage: suporte a SFTP](https://learn.microsoft.com/azure/storage/blobs/secure-file-transfer-protocol-support#pricing-and-billing) |
| TLS mínimo (ideal: 1.2 ou superior) | [MCSB v1 DP-3](https://learn.microsoft.com/security/benchmark/azure/mcsb-data-protection#dp-3-encrypt-sensitive-data-in-transit) |
| Trusted Launch (ideal: Sim) | [Trusted Launch](https://learn.microsoft.com/azure/virtual-machines/trusted-launch) |
| Usuário admin = credencial local (ideal: Desligado) | [ACR: conta de administrador](https://learn.microsoft.com/azure/container-registry/container-registry-authentication#admin-account) |
| Usuários locais do storage (ideal: Desligado se o SFTP não for usado) | referência do projeto — sem valor publicado no Learn |

## m8-3-fonte-arm

**Fonte · requisição ARM (não é KQL; o Resource Graph não é fonte de inventário de bloqueios)**  
Execute no Azure Cloud Shell (somente leitura), trocando `<subscriptionId>` pela assinatura selecionada:
```
az rest --method get --url "https://management.azure.com/subscriptions/<subscriptionId>/providers/Microsoft.Authorization/locks?api-version=2016-09-01"
```
O painel lê **só a primeira página**. Se a resposta tiver `nextLink`, faça GET nessa URL até ele não aparecer (`az lock list --subscription <subscriptionId>` pagina por você). `value` vazio = nenhum bloqueio retornado para você nessa página; 403 = sem permissão (exige `Microsoft.Authorization/locks/read`); outros erros = inconclusivo. Referência: [Management Locks - List At Subscription Level](https://learn.microsoft.com/rest/api/resources/management-locks/list-at-subscription-level?view=rest-resources-2016-09-01).

## m8-3-fonte-kql

**Fonte · KQL de Logs (histórico, não inventário atual)**  
Abra **Logs** no mesmo workspace escolhido em *Workspace (Logs)* e troque `7d` pelo *Período* selecionado no topo. O escopo é só esse workspace e período; não é filtrado por *Assinatura para bloqueios*.
```kusto
AzureActivity
| where TimeGenerated > ago(7d)
| where OperationNameValue in~ ('MICROSOFT.AUTHORIZATION/LOCKS/WRITE', 'MICROSOFT.AUTHORIZATION/LOCKS/DELETE')
| where ActivityStatusValue in~ ('Success', 'Succeeded')
| extend Rid = iff(isnotempty(_ResourceId), _ResourceId, tostring(Properties_d.entity))
| extend LockScope = extract(@'(?i)^(/subscriptions/[^/]+(?:/.+?)?)/providers/microsoft\.authorization/locks/([^/]+)$', 1, Rid), LockName = extract(@'(?i)^(/subscriptions/[^/]+(?:/.+?)?)/providers/microsoft\.authorization/locks/([^/]+)$', 2, Rid)
| extend Action = iff(OperationNameValue endswith '/DELETE', 'Deleted', 'Created or updated')
| project TimeGenerated, Action, LockName = iff(isempty(LockName), '(not parsed)', LockName), LockScope, SubscriptionId, ResourceGroup,
    UnparsedResourceId = iff(isempty(LockName), Rid, '')
| order by TimeGenerated desc
| take 1000
```
Colunas: [AzureActivity](https://learn.microsoft.com/azure/azure-monitor/reference/tables/azureactivity). Evento ausente não prova que nada mudou (exportação do log de atividades, retenção, período).

## kql-dns-copiavel

**Onde colar:** Azure Monitor → Logs do workspace selecionado em 🛡️ Workspace (Logs) (não Resource Graph/ARG). Texto estático: abrir este bloco não consulta nada.

**Tempo:** a consulta define a própria janela (`janela = 1d`); no seletor de tempo de Logs use **Definir na consulta**. A TI usa um recorte fixo de até 90 dias.

**Padrões copiados:** TI desligada (`incluirTI = false`) e lista manual vazia: nada é avaliado e a saída é uma única linha *Nenhum indicador disponível*. Para reproduzir a seleção do painel, ajuste `janela`, `incluirTI = true` e/ou a lista entre aspas em `manuais` (domínios separados por vírgula). A cópia não leva valores do locatário; a versão parametrizada é `egr_dns` no Editor Avançado.

**Esquemas (Microsoft):** [DeviceNetworkEvents](https://learn.microsoft.com/defender-xdr/advanced-hunting-devicenetworkevents-table) · [DeviceEvents](https://learn.microsoft.com/defender-xdr/advanced-hunting-deviceevents-table) · [ThreatIntelIndicators](https://learn.microsoft.com/azure/azure-monitor/reference/tables/threatintelindicators) · [ThreatIntelligenceIndicator](https://learn.microsoft.com/azure/azure-monitor/reference/tables/threatintelligenceindicator). A lógica de correspondência é deste workbook, não um exemplo oficial.

### KQL de DNS e conexões · cópia com padrões (Logs)

```kusto
let janela = 1d;
let incluirTI = false;
let manuais = split(replace_string(tolower(""), ' ', ''), ','); // domains inside the quotes, comma-separated
let ti = union isfuzzy=true (datatable(Ind:string)[]),
 (ThreatIntelIndicators | where incluirTI and TimeGenerated > ago(90d) | extend k=tostring(column_ifexists('ObservableKey', '')), v=tostring(column_ifexists('ObservableValue', '')), a=tostring(column_ifexists('IsActive', '')) | where k == 'domain-name:value' and a =~ 'true' | project Ind=tolower(v)),
 (ThreatIntelligenceIndicator | where incluirTI and TimeGenerated > ago(90d) | extend v=tostring(column_ifexists('DomainName', '')), a=tostring(column_ifexists('Active', '')) | where isnotempty(v) and a =~ 'true' | project Ind=tolower(v));
let inds = toscalar(union (ti), (print Ind=manuais | mv-expand Ind to typeof(string)) | where isnotempty(Ind) | summarize make_set(Ind, 100000));
let nomes = union isfuzzy=true (datatable(TimeGenerated:datetime, DeviceId:string, DeviceName:string, Nome:string, Proc:string, Fonte:string)[]),
 (DeviceNetworkEvents | where TimeGenerated > ago(janela) and isnotempty(RemoteUrl) | project TimeGenerated, DeviceId, DeviceName, Nome=extract(@'^(?:[a-z]+://)?([^/:?#]+)', 1, tolower(RemoteUrl)), Proc=tolower(InitiatingProcessFileName), Fonte='Conexão'),
 (DeviceEvents | where TimeGenerated > ago(janela) and ActionType == 'DnsQueryResponse' | project TimeGenerated, DeviceId, DeviceName, Nome=tolower(tostring(parse_json(AdditionalFields).DnsQueryString)), Proc=tolower(InitiatingProcessFileName), Fonte='Consulta DNS');
nomes
| where array_length(inds) > 0 and isnotempty(Nome)
| extend Nome = trim_end(@'\.', Nome), L = split(trim_end(@'\.', Nome), '.')
| extend S2 = strcat_array(array_slice(L, -2, -1), '.'), S3 = strcat_array(array_slice(L, -3, -1), '.')
| extend Indicador = case(set_has_element(inds, Nome), Nome, set_has_element(inds, S3), S3, set_has_element(inds, S2), S2, '')
| where isnotempty(Indicador)
| summarize Eventos=count(), NomesDistintos=dcount(Nome), Fontes=make_set(Fonte), Processos=make_set(Proc, 5), Primeiro=min(TimeGenerated), Ultimo=max(TimeGenerated), Dispositivo=take_any(DeviceName) by DeviceId, Indicador
| extend Origem = iff(set_has_element(manuais, Indicador), 'Lista manual', 'Threat intelligence do workspace'), Situacao = 'Candidato à triagem: correspondência com indicador conhecido (pode ser teste autorizado; não prova exfiltração)'
| project Situacao, Dispositivo, DeviceId, Indicador, Origem, Eventos, NomesDistintos, Fontes, Processos, Primeiro, Ultimo
| union (print Situacao = 'Nenhum indicador disponível para o modo selecionado: nada foi avaliado' | where array_length(inds) == 0)
| order by Eventos desc
```

## kql-bits-copiavel

Texto estático: mostrar não executa consultas. **Reproduzir** · escopo: o mesmo workspace de *Workspace (Logs)* · fonte: `DeviceInfo`, `DeviceNetworkEvents`, `DeviceProcessEvents` · tempo: `janela` = *Janela recente (BITS)*, `base` = *Linha de base*. No Azure Monitor Logs, selecione só o workspace autorizado e **Definir na consulta**. As cópias usam as 24 h mais recentes, linha de base de 30 dias e nenhuma exceção; ajuste `janela`, `base` e, na primeira consulta, a lista de exceções para replicar o painel. As versões parametrizadas são `per_bits` e `per_bits_ctx` no Editor Avançado.

### BITS · evidência de processo dedicado

```kusto
let janela = 1d;
let base = 30d;
let excecoes = split(replace_string(tolower(""), ' ', ''), ';');
let servidores = DeviceInfo | where TimeGenerated > ago(base + janela) and DeviceType == 'Server' | summarize arg_max(TimeGenerated, DeviceName, OSPlatform), PrimeiroRelato=min(TimeGenerated) by DeviceId;
let eventos = DeviceNetworkEvents
| where TimeGenerated > ago(base + janela)
| where ActionType in ('ConnectionSuccess', 'ConnectionFailed') and RemoteIPType == 'Public'
| where InitiatingProcessFileName =~ 'svchost.exe' and InitiatingProcessCommandLine matches regex @'(?i)\s-s\s+BITS(\s|$)'
| where DeviceId in ((servidores | project DeviceId))
| project TimeGenerated, DeviceId, RemoteIP, RemotePort, ActionType;
let historico = eventos | where TimeGenerated <= ago(janela) | distinct DeviceId, RemoteIP, RemotePort | extend VistoAntes=true;
eventos
| where TimeGenerated > ago(janela)
| summarize Sucesso=countif(ActionType == 'ConnectionSuccess'), Falha=countif(ActionType == 'ConnectionFailed'), Primeiro=min(TimeGenerated), Ultimo=max(TimeGenerated) by DeviceId, RemoteIP, RemotePort
| where strcat(tolower(DeviceId), '|', tolower(RemoteIP), '|', tostring(RemotePort)) !in (excecoes)
| join kind=leftouter historico on DeviceId, RemoteIP, RemotePort
| join kind=inner servidores on DeviceId
| extend BaseSuficiente = coalesce(PrimeiroRelato <= ago(base + janela) + 1d, false)
| extend Historico = case(not(BaseSuficiente), 'Linha de base insuficiente', coalesce(VistoAntes, false), 'Já observado na linha de base', 'Novo em relação ao histórico observado')
| project Historico, Servidor=DeviceName, DeviceId, RemoteIP, RemotePort, Sucesso, Falha, Primeiro, Ultimo, Atribuicao='Exata (svchost dedicado ao BITS)'
| order by Historico desc, Ultimo desc
```

### BITS · contexto não atribuível

```kusto
let janela = 1d;
let base = 30d;
let servidores = DeviceInfo | where TimeGenerated > ago(base + janela) and DeviceType == 'Server' | summarize arg_max(TimeGenerated, DeviceName, OSPlatform), PrimeiroRelato=min(TimeGenerated) by DeviceId;
let agregada = DeviceNetworkEvents
| where TimeGenerated > ago(janela)
| where ActionType == 'ConnectionSuccess' and RemoteIPType == 'Public'
| where InitiatingProcessFileName =~ 'svchost.exe' and InitiatingProcessCommandLine matches regex @'(?i)\s-k\s+netsvcs' and not(InitiatingProcessCommandLine matches regex @'(?i)\s-s\s')
| summarize ConexoesSvchostCompartilhado=count(), DestinosSvchostCompartilhado=dcount(RemoteIP) by DeviceId;
let bitsadmin = DeviceProcessEvents
| where TimeGenerated > ago(janela)
| where ActionType == 'ProcessCreated' and FileName =~ 'bitsadmin.exe'
| summarize ExecucoesBitsadmin=count(), ContasBitsadmin=make_set(tolower(AccountName), 5) by DeviceId;
servidores
| join kind=leftouter agregada on DeviceId
| join kind=leftouter bitsadmin on DeviceId
| where isnotnull(ConexoesSvchostCompartilhado) or isnotnull(ExecucoesBitsadmin)
| project Servidor=DeviceName, DeviceId, ExecucoesBitsadmin=coalesce(ExecucoesBitsadmin, 0), ContasBitsadmin, ConexoesSvchostCompartilhado=coalesce(ConexoesSvchostCompartilhado, 0), DestinosSvchostCompartilhado=coalesce(DestinosSvchostCompartilhado, 0), Atribuicao='Agregada: svchost compartilhado inclui outros serviços; não atribuível ao BITS'
| order by ExecucoesBitsadmin desc
```

## consulta-arg-configuracao

**Configuração** - representativa da consulta da grade na 1.0.8; texto estático, não executado. As grades de 1.0.9 a 1.0.15 passaram a incluir campos como SubscriptionId e, no Defender, AssessmentKey quando disponível - veja o CHANGELOG para as diferenças exatas antes de tratar este texto como idêntico byte a byte à consulta publicada.

```kusto
resources
| where type in~ ('microsoft.cache/redis','microsoft.cognitiveservices/accounts','microsoft.compute/virtualmachines','microsoft.containerregistry/registries','microsoft.containerservice/managedclusters','microsoft.databricks/workspaces','microsoft.dataprotection/backupvaults','microsoft.dbformysql/flexibleservers','microsoft.dbforpostgresql/flexibleservers','microsoft.documentdb/databaseaccounts','microsoft.eventhub/namespaces','microsoft.keyvault/vaults','microsoft.network/applicationgateways','microsoft.network/azurefirewalls','microsoft.network/publicipaddresses','microsoft.network/virtualnetworks','microsoft.operationalinsights/workspaces','microsoft.recoveryservices/vaults','microsoft.servicebus/namespaces','microsoft.sql/servers','microsoft.storage/storageaccounts','microsoft.web/sites')
| extend NetPublic=tostring(properties.publicNetworkAccess), NetDefault=tostring(properties.networkAcls.defaultAction), LocalAuthDisabled=tostring(properties.disableLocalAuth)
| extend RedePermissiva=(NetPublic =~ 'Enabled' and NetDefault =~ 'Allow'), RedeBloqueadora=(NetPublic =~ 'Disabled' or NetDefault =~ 'Deny')
| extend c=pack_array(iff(type =~ 'microsoft.storage/storageaccounts' and tostring(properties.allowBlobPublicAccess) != 'false','ANON',''),iff(type =~ 'microsoft.cognitiveservices/accounts' and not(RedeBloqueadora) and LocalAuthDisabled !~ 'true','IAPUB',''),iff(type =~ 'microsoft.keyvault/vaults' and not(RedeBloqueadora),'KVA',''),iff(type in~ ('microsoft.sql/servers','microsoft.dbforpostgresql/flexibleservers','microsoft.dbformysql/flexibleservers','microsoft.documentdb/databaseaccounts') and coalesce(tostring(properties.publicNetworkAccess),tostring(properties.network.publicNetworkAccess)) !~ 'Disabled','DBP',''),iff(type =~ 'microsoft.operationalinsights/workspaces' and toint(properties.retentionInDays) < 90,'RET',''),iff(type =~ 'microsoft.storage/storageaccounts' and (tostring(properties.isSftpEnabled) == 'true' or tostring(properties.isLocalUserEnabled) == 'true'),'SFTP',''),iff(type =~ 'microsoft.storage/storageaccounts' and (tostring(properties.allowCrossTenantReplication) == 'true' or (isempty(tostring(properties.allowCrossTenantReplication)) and todatetime(properties.creationTime) < datetime(2023-12-15))),'CROSS',''),iff(type =~ 'microsoft.containerservice/managedclusters' and tobool(properties.disableLocalAccounts) != true,'AKSL',''),iff(type =~ 'microsoft.storage/storageaccounts' and tostring(properties.allowSharedKeyAccess) != 'false','SK',''),iff(type =~ 'microsoft.keyvault/vaults' and tobool(properties.enablePurgeProtection) != true,'KVP',''),iff(type =~ 'microsoft.web/sites' and tobool(properties.httpsOnly) != true,'HTTP',''),iff(type in~ ('microsoft.recoveryservices/vaults','microsoft.dataprotection/backupvaults') and coalesce(tostring(properties.securitySettings.softDeleteSettings.softDeleteState),tostring(properties.securitySettings.softDeleteSettings.state)) !in~ ('Enabled','AlwaysON','On'),'BKSD',''),iff(type =~ 'microsoft.databricks/workspaces' and tostring(properties.computeMode) !~ 'Serverless' and tostring(properties.parameters.enableNoPublicIp.value) =~ 'false','DBX',''),iff(type =~ 'microsoft.cognitiveservices/accounts' and coalesce(array_length(properties.privateEndpointConnections),0) == 0,'AIPE',''),iff((type =~ 'microsoft.storage/storageaccounts' and tostring(properties.minimumTlsVersion) !in~ ('TLS1_2','TLS1_3')) or (type =~ 'microsoft.sql/servers' and tostring(properties.minimalTlsVersion) !in ('1.2','1.3')) or (type =~ 'microsoft.cache/redis' and tostring(properties.minimumTlsVersion) !in ('1.2','1.3')),'TLS',''),iff(type =~ 'microsoft.network/applicationgateways' and tostring(properties.sku.tier) !in~ ('WAF','WAF_v2') and isempty(tostring(properties.firewallPolicy.id)),'WAF',''),iff(type =~ 'microsoft.containerregistry/registries' and tobool(properties.adminUserEnabled) == true,'ACRA',''),iff(type in~ ('microsoft.eventhub/namespaces','microsoft.servicebus/namespaces') and tobool(properties.disableLocalAuth) != true,'SAS',''),iff(type =~ 'microsoft.compute/virtualmachines' and tobool(properties.securityProfile.encryptionAtHost) != true,'VMEH',''),iff(type =~ 'microsoft.containerservice/managedclusters' and tobool(properties.securityProfile.defender.securityMonitoring.enabled) != true,'SENSOR',''),iff(type =~ 'microsoft.recoveryservices/vaults' and tostring(properties.securitySettings.multiUserAuthorization) !~ 'Enabled' and coalesce(array_length(properties.resourceGuardOperationRequests),0) == 0,'MUA',''),iff(type =~ 'microsoft.network/virtualnetworks' and tostring(properties.enableDdosProtection) != 'true','DDOS',''),iff(type =~ 'microsoft.network/publicipaddresses' and isempty(tostring(properties.ipConfiguration.id)) and isempty(tostring(properties.natGateway.id)),'PIPU',''),iff(type in~ ('microsoft.recoveryservices/vaults','microsoft.dataprotection/backupvaults','microsoft.network/virtualnetworks','microsoft.network/azurefirewalls','microsoft.sql/servers','microsoft.operationalinsights/workspaces','microsoft.containerservice/managedclusters'),'LOCK',''))
| mv-expand c limit 2000
| extend c=tostring(c)
| where isnotempty(c)
| extend Evidencia=case(c == 'ANON',strcat('allowBlobPublicAccess=',tostring(properties.allowBlobPublicAccess)),c == 'IAPUB',strcat('publicNetworkAccess=', case(isempty(NetPublic), 'property not exposed', NetPublic in~ ('Enabled','Disabled'), NetPublic, strcat('unrecognized value (', NetPublic, ')')), '; ', 'defaultAction=', case(isempty(NetDefault), 'property not exposed', NetDefault in~ ('Allow','Deny'), NetDefault, strcat('unrecognized value (', NetDefault, ')')), '; ', 'disableLocalAuth=', case(isempty(LocalAuthDisabled), 'property not exposed', LocalAuthDisabled in~ ('true','false'), LocalAuthDisabled, strcat('unrecognized value (', LocalAuthDisabled, ')')), '; internet reachability not verified'),c == 'KVA',strcat('publicNetworkAccess=', case(isempty(NetPublic), 'property not exposed', NetPublic in~ ('Enabled','Disabled'), NetPublic, strcat('unrecognized value (', NetPublic, ')')), '; ', 'defaultAction=', case(isempty(NetDefault), 'property not exposed', NetDefault in~ ('Allow','Deny'), NetDefault, strcat('unrecognized value (', NetDefault, ')')), '; internet reachability not verified'),c == 'DBP',strcat('publicNetworkAccess=',iff(isempty(coalesce(tostring(properties.publicNetworkAccess),tostring(properties.network.publicNetworkAccess))),'property not exposed',coalesce(tostring(properties.publicNetworkAccess),tostring(properties.network.publicNetworkAccess))),'; firewall rules and internet reachability not verified'),c == 'RET',strcat('retentionInDays=',tostring(properties.retentionInDays)),c == 'SFTP',strcat('isSftpEnabled=',tostring(properties.isSftpEnabled),'; isLocalUserEnabled=',tostring(properties.isLocalUserEnabled)),c == 'CROSS',strcat('allowCrossTenantReplication=',tostring(properties.allowCrossTenantReplication)),c == 'AKSL',strcat('disableLocalAccounts=',tostring(properties.disableLocalAccounts)),c == 'SK',strcat('allowSharedKeyAccess=',tostring(properties.allowSharedKeyAccess)),c == 'KVP',strcat('enablePurgeProtection=',tostring(properties.enablePurgeProtection)),c == 'HTTP',strcat('httpsOnly=',tostring(properties.httpsOnly)),c == 'BKSD',strcat('softDelete=',coalesce(tostring(properties.securitySettings.softDeleteSettings.softDeleteState),tostring(properties.securitySettings.softDeleteSettings.state))),c == 'DBX',strcat('enableNoPublicIp=',tostring(properties.parameters.enableNoPublicIp.value)),c == 'AIPE','privateEndpointConnections=0',c == 'TLS',strcat('Minimum TLS=',coalesce(tostring(properties.minimumTlsVersion),tostring(properties.minimalTlsVersion),'(empty)')),c == 'WAF',strcat('sku.tier=',tostring(properties.sku.tier)),c == 'ACRA','adminUserEnabled=true',c == 'SAS',strcat('disableLocalAuth=',tostring(properties.disableLocalAuth)),c == 'VMEH',strcat('encryptionAtHost=',tostring(properties.securityProfile.encryptionAtHost)),c == 'SENSOR',strcat('securityMonitoring=',tostring(properties.securityProfile.defender.securityMonitoring.enabled)),c == 'MUA',strcat('multiUserAuthorization=',tostring(properties.securitySettings.multiUserAuthorization)),c == 'DDOS',strcat('enableDdosProtection=',tostring(properties.enableDdosProtection)),c == 'PIPU','No association',c == 'LOCK','Resource Graph does not read locks: review in the Azure API grid','')
| project subscriptionId, Recurso=id, CriterioId=strcat('CFG|',c), Leitura=case(c == 'ANON','Observado',c == 'IAPUB',iff(RedePermissiva and LocalAuthDisabled =~ 'false','Observado','Conferir'),c == 'KVA',iff(RedePermissiva,'Observado','Conferir'),c == 'DBP',iff(coalesce(tostring(properties.publicNetworkAccess),tostring(properties.network.publicNetworkAccess)) =~ 'Enabled','Observado','Conferir'),c == 'RET','Observado',c == 'SFTP','Observado',c == 'CROSS','Observado',c == 'AKSL','Observado',c == 'SK','Observado',c == 'KVP','Observado',c == 'HTTP','Observado',c == 'BKSD','Observado',c == 'DBX','Observado',c == 'AIPE','Observado',c == 'TLS','Observado',c == 'WAF','Observado',c == 'ACRA','Observado',c == 'SAS','Observado',c == 'VMEH','Observado',c == 'SENSOR','Observado',c == 'MUA','Observado',c == 'DDOS','Observado',c == 'PIPU','Observado',c == 'LOCK','Conferir',''), SinalFonte='Resource configuration (ARG)', Criterio=case(c == 'ANON','Storage with anonymous access allowed',c == 'IAPUB',iff(RedePermissiva and LocalAuthDisabled =~ 'false','AI: permissive network configuration and local authentication','AI: insufficient evidence'),c == 'KVA',iff(RedePermissiva,'Key Vault: permissive network configuration','Key Vault: insufficient evidence'),c == 'DBP',iff(coalesce(tostring(properties.publicNetworkAccess),tostring(properties.network.publicNetworkAccess)) =~ 'Enabled','Database with public endpoint enabled (configuration; firewall not evaluated; a private endpoint does not offset it)','Database: public access undetermined or unrecognized value'),c == 'RET','Workspace with retentionInDays < 90 (local criterion; confirm the requirement)',c == 'SFTP','Storage with SFTP or local users',c == 'CROSS','Storage with cross-tenant replication',c == 'AKSL','AKS with local accounts',c == 'SK','Storage with shared key',c == 'KVP','Key Vault without purge protection',c == 'HTTP','App Service without HTTPS required',c == 'BKSD','Backup vault without soft delete',c == 'DBX','Databricks without No Public IP',c == 'AIPE','AI without private endpoint',c == 'TLS','Minimum TLS below 1.2',c == 'WAF','Application Gateway without WAF',c == 'ACRA','ACR with admin user',c == 'SAS','Event Hubs or Service Bus with SAS',c == 'VMEH','VM without encryption at host',c == 'SENSOR','AKS without the Defender sensor',c == 'MUA','Vault without Multi-User Authorization',c == 'DDOS','VNet without DDoS Protection',c == 'PIPU','Unused public IP',c == 'LOCK','Review: ARG proves neither the presence nor the absence of a lock',''), Acao=case(c == 'ANON','Set allowBlobPublicAccess = false and review public containers',c == 'IAPUB',iff(RedePermissiva and LocalAuthDisabled =~ 'false','Evaluate disabling local authentication and restricting the network','Confirm the AI account network and local authentication at the source; do not assume exposure'),c == 'KVA',iff(RedePermissiva,'Evaluate restricting the Key Vault network; confirm impact and dependencies','Confirm the Key Vault network configuration at the source; do not assume exposure'),c == 'DBP','Disable public access (or restrict the firewall) and use a private endpoint',c == 'RET','Confirm the retention requirement (investigation and legal) and adjust retentionInDays if needed',c == 'SFTP','Disable SFTP and local users if not needed',c == 'CROSS','Set allowCrossTenantReplication = false',c == 'AKSL','Disable local accounts and use Microsoft Entra ID',c == 'SK','Disable Shared Key (allowSharedKeyAccess = false) after migrating clients to Entra ID',c == 'KVP','Enable purge protection',c == 'HTTP','Enable HTTPS Only',c == 'BKSD','Enable soft delete (preferably always-on)',c == 'DBX','Use secure cluster connectivity (No Public IP)',c == 'AIPE','Create a private endpoint and disable public access',c == 'TLS','Set minimum TLS 1.2',c == 'WAF','Use the WAF_v2 SKU with a WAF policy in Prevention',c == 'ACRA','Disable the admin user and use Entra ID',c == 'SAS','Disable local authentication (SAS) and use Entra ID',c == 'VMEH','Enable encryption at host',c == 'SENSOR','Enable the Defender for Containers sensor',c == 'MUA','Configure Multi-User Authorization with Resource Guard',c == 'DDOS','Evaluate DDoS Network or IP Protection for VNets with public resources',c == 'PIPU','Remove the unassociated public IP',c == 'LOCK','Review locks in Governance › 8.3; ARG does not evaluate locks',''), Evidencia, ComoCorrigir=case(c == 'ANON','https://learn.microsoft.com/azure/storage/blobs/anonymous-read-access-prevent',c == 'IAPUB','https://learn.microsoft.com/azure/ai-services/disable-local-auth',c == 'KVA','https://learn.microsoft.com/azure/key-vault/general/network-security',c == 'DBP','https://learn.microsoft.com/azure/azure-sql/database/connectivity-settings',c == 'RET','https://learn.microsoft.com/azure/azure-monitor/logs/data-retention-configure',c == 'SFTP','https://learn.microsoft.com/azure/storage/blobs/secure-file-transfer-protocol-support',c == 'CROSS','https://learn.microsoft.com/azure/storage/blobs/object-replication-prevent-cross-tenant-policies',c == 'AKSL','https://learn.microsoft.com/azure/aks/manage-local-accounts-managed-azure-ad',c == 'SK','https://learn.microsoft.com/azure/storage/common/shared-key-authorization-prevent',c == 'KVP','https://learn.microsoft.com/azure/key-vault/general/soft-delete-overview',c == 'HTTP','https://learn.microsoft.com/azure/app-service/configure-common',c == 'BKSD','https://learn.microsoft.com/azure/backup/backup-azure-security-feature-cloud',c == 'DBX','https://learn.microsoft.com/azure/databricks/security/network/classic/secure-cluster-connectivity',c == 'AIPE','https://learn.microsoft.com/azure/ai-services/cognitive-services-virtual-networks',c == 'TLS','https://learn.microsoft.com/azure/storage/common/transport-layer-security-configure-minimum-version',c == 'WAF','https://learn.microsoft.com/azure/web-application-firewall/ag/ag-overview',c == 'ACRA','https://learn.microsoft.com/azure/container-registry/container-registry-authentication',c == 'SAS','https://learn.microsoft.com/azure/event-hubs/authenticate-shared-access-signature',c == 'VMEH','https://learn.microsoft.com/azure/virtual-machines/disk-encryption-overview',c == 'SENSOR','https://learn.microsoft.com/azure/defender-for-cloud/defender-for-containers-enable',c == 'MUA','https://learn.microsoft.com/azure/backup/multi-user-authorization',c == 'DDOS','https://learn.microsoft.com/azure/ddos-protection/ddos-protection-overview',c == 'PIPU','https://learn.microsoft.com/azure/virtual-network/ip-services/public-ip-addresses',c == 'LOCK','https://learn.microsoft.com/azure/azure-resource-manager/management/lock-resources',''), Servico=type, OwnerPelaTag=coalesce(tostring(tags.owner), tostring(tags.Owner), tostring(tags.responsavel), tostring(tags.Responsavel), tostring(tags['responsável'])), EquipeSugerida=case(c == 'ANON','Platform',c == 'IAPUB','AI and data',c == 'KVA','Security',c == 'DBP','Data',c == 'RET','Platform',c == 'SFTP','Platform',c == 'CROSS','Platform',c == 'AKSL','Platform',c == 'SK','Platform',c == 'KVP','Security',c == 'HTTP','Applications',c == 'BKSD','Platform',c == 'DBX','Data',c == 'AIPE','AI and data',c == 'TLS','Platform',c == 'WAF','Network',c == 'ACRA','Platform',c == 'SAS','Applications',c == 'VMEH','Platform',c == 'SENSOR','Security',c == 'MUA','Platform',c == 'DDOS','Network',c == 'PIPU','Network',c == 'LOCK','Governance','')
| union (resources
| where (array_length(split(type,'/')) == 2 or type in~ ('microsoft.automation/automationaccounts/configurations','microsoft.automation/automationaccounts/runbooks','microsoft.automation/automationaccounts/runtimes','microsoft.azurearcdata/sqlserverinstances/databases','microsoft.cdn/profiles/afdendpoints','microsoft.cdn/profiles/endpoints','microsoft.cognitiveservices/accounts/projects','microsoft.compute/capacityreservationgroups/capacityreservations','microsoft.compute/galleries/applications','microsoft.compute/galleries/applications/versions','microsoft.compute/galleries/images','microsoft.compute/galleries/images/versions','microsoft.compute/hostgroups/hosts','microsoft.compute/virtualmachines/extensions','microsoft.compute/virtualmachines/runcommands','microsoft.compute/virtualmachines/vmapplications','microsoft.containerregistry/registries/agentpools','microsoft.containerregistry/registries/replications','microsoft.containerregistry/registries/tasks','microsoft.containerregistry/registries/webhooks','microsoft.hybridcompute/machines/extensions','microsoft.hybridcompute/machines/licenseprofiles','microsoft.machinelearningservices/workspaces/batchendpoints','microsoft.machinelearningservices/workspaces/batchendpoints/deployments','microsoft.machinelearningservices/workspaces/onlineendpoints','microsoft.machinelearningservices/workspaces/onlineendpoints/deployments','microsoft.machinelearningservices/workspaces/serverlessendpoints','microsoft.netapp/netappaccounts/capacitypools','microsoft.netapp/netappaccounts/capacitypools/volumes','microsoft.netapp/netappaccounts/backupvaults','microsoft.netapp/netappaccounts/snapshotpolicies','microsoft.network/networkwatchers/connectionmonitors','microsoft.network/networkwatchers/flowlogs','microsoft.signalrservice/signalr/replicas','microsoft.signalrservice/webpubsub/replicas','microsoft.sql/managedinstances/databases','microsoft.sql/servers/databases','microsoft.sql/servers/elasticpools','microsoft.sql/servers/jobagents'))
| extend Chaves=bag_keys(tags)
| extend QtdTags=coalesce(array_length(Chaves),0)
| mv-expand Chave=iff(QtdTags > 0, Chaves, dynamic(['-'])) limit 2000
| extend K=tolower(tostring(Chave))
| extend EhResp=iff(QtdTags > 0 and (K contains 'owner' or K contains 'dono' or K contains 'responsavel' or K contains 'responsável' or K contains 'contact' or K contains 'contato' or K contains 'team' or K contains 'equipe' or K contains 'costcenter' or K contains 'cost center' or K contains 'cost-center' or K contains 'cost_center' or K contains 'cost.center' or K contains 'centro'),1,0)
| summarize TemResp=max(EhResp), QtdTags=max(QtdTags), ChavesTexto=take_any(tostring(Chaves)), Tipo=take_any(type) by subscriptionId, Recurso=id
| where TemResp == 0
| extend Critico=Tipo in~ ('microsoft.storage/storageaccounts','microsoft.keyvault/vaults','microsoft.sql/servers','microsoft.dbforpostgresql/flexibleservers','microsoft.dbformysql/flexibleservers','microsoft.documentdb/databaseaccounts','microsoft.containerservice/managedclusters','microsoft.cognitiveservices/accounts','microsoft.operationalinsights/workspaces','microsoft.recoveryservices/vaults','microsoft.dataprotection/backupvaults','microsoft.network/azurefirewalls','microsoft.network/virtualnetworks')
| extend c=case(Critico,'OWNR_CRIT',QtdTags == 0,'TAG0','OWNR')
| project subscriptionId, Recurso, CriterioId=strcat('CFG|',c), Leitura='Observado', SinalFonte='Resource tags (ARG)', Criterio=case(Critico,'Critical resource without an owner tag',QtdTags == 0,'Resource without any tag','Resource with tags, no owner'), Acao=iff(QtdTags == 0,'Apply the tagging standard (with owner) and a required-tag policy','Add the owner tag and a required-tag policy'), Evidencia=iff(QtdTags == 0,'No tags',strcat('Existing keys, none for owner: ',ChavesTexto)), ComoCorrigir='https://learn.microsoft.com/azure/azure-resource-manager/management/tag-policies', Servico=Tipo, OwnerPelaTag='', EquipeSugerida='Governance')
| extend Criterio=strcat('Local plan criterion: ',Criterio)
| join kind=leftouter (resourcecontainers
| where type =~ 'microsoft.resources/subscriptions'
| project subscriptionId, Subscription=name) on subscriptionId
| extend Fonte='Configuração', Subscription=coalesce(Subscription,subscriptionId,'(management group)')
| extend IdItem=strcat(Fonte,'|',tolower(Recurso),'|',tolower(CriterioId))
| extend ResourceGroup=extract(@'(?i)/resourcegroups/([^/]+)',1,Recurso), ConsultaUTC=format_datetime(now(),'yyyy-MM-dd HH:mm'), Status='', Responsavel='', DataConclusao=''
| extend RankOrdenacao=case(Leitura == 'Observado',0,Leitura == 'Conferir',1,2), OrdemSinal=case(CriterioId endswith '|OWNR_CRIT',1,CriterioId endswith '|TAG0',2,CriterioId endswith '|OWNR',3,0)
| order by RankOrdenacao asc, OrdemSinal asc, Acao asc, IdItem asc
| project IdItem, Leitura, SinalFonte, Criterio, Acao, Recurso, Subscription, ResourceGroup, Servico, Fonte, OwnerPelaTag, EquipeSugerida, Evidencia, ComoCorrigir, ConsultaUTC, Status, Responsavel, DataConclusao
| take 1000
```

## consulta-arg-rede

**Rede** - representativa da consulta da grade na 1.0.8; texto estático, não executado. As grades de 1.0.9 a 1.0.15 passaram a incluir campos como SubscriptionId e, no Defender, AssessmentKey quando disponível - veja o CHANGELOG para as diferenças exatas antes de tratar este texto como idêntico byte a byte à consulta publicada.

```kusto
resources
| where type =~ 'microsoft.network/networksecuritygroups'
| extend Assoc=coalesce(array_length(properties.subnets),0)+coalesce(array_length(properties.networkInterfaces),0)
| mv-expand r=properties.securityRules limit 2000
| where tostring(r.properties.direction) == 'Inbound' and tostring(r.properties.access) == 'Allow'
| extend Origem=iff(isnotempty(tostring(r.properties.sourceAddressPrefix)),tostring(r.properties.sourceAddressPrefix),strcat_array(r.properties.sourceAddressPrefixes,',')), Porta=iff(isnotempty(tostring(r.properties.destinationPortRange)),tostring(r.properties.destinationPortRange),strcat_array(r.properties.destinationPortRanges,',')), RegraNome=tostring(r.name), RegraPrio=tostring(r.properties.priority)
| extend SrcL=strcat(',',replace_string(tolower(Origem),' ',''),',')
| extend SrcInet=SrcL contains ',*,' or SrcL contains ',internet,' or SrcL contains ',any,' or SrcL contains ',0.0.0.0/0,' or SrcL contains ',::/0,'
| where SrcInet
| mv-expand Item=split(replace_string(Porta,' ',''),',') limit 2000
| extend Item=tostring(Item)
| extend lo=toint(iff(Item == '*','0',tostring(split(Item,'-')[0]))), hi=toint(iff(Item == '*','65535',tostring(split(Item,'-')[-1])))
| extend Grave=(lo == 0 and hi == 65535) or (lo <= 22 and hi >= 22) or (lo <= 3389 and hi >= 3389) or (lo <= 445 and hi >= 445) or (lo <= 5985 and hi >= 5985) or (lo <= 5986 and hi >= 5986) or (lo <= 1433 and hi >= 1433) or (lo <= 3306 and hi >= 3306) or (lo <= 5432 and hi >= 5432) or (lo <= 1521 and hi >= 1521) or (lo <= 27017 and hi >= 27017) or (lo <= 6379 and hi >= 6379) or (lo <= 9200 and hi >= 9200) or (lo <= 2375 and hi >= 2375) or (lo <= 2376 and hi >= 2376) or (lo <= 10250 and hi >= 10250)
| summarize Grave=max(toint(Grave)) by subscriptionId, Recurso=id, RegraNome, RegraPrio, Origem, Porta, Assoc
| extend Regra=strcat('rule ',RegraNome,' (priority ',RegraPrio,'; source ',Origem,'; port ',Porta,')')
| summarize Regras=make_set(Regra,20), QtdRegras=count() by subscriptionId, Recurso, Grave, Assoc
| project subscriptionId, Recurso, CriterioId=iff(Grave == 1,'NET|NSG-GRAVE','NET|NSG-INTERNET'), Leitura=iff(Assoc == 0,'Conferir','Observado'), SinalFonte=iff(Grave == 1,'Internet Allow rule with a management or data port','Internet Allow rule'), Criterio=case(Assoc == 0,'NSG without association (rule has no current effect)',Grave == 1,'Associated NSG with a management or data port open to an internet source (configuration)','Associated NSG with a port open to an internet source (configuration)'), Acao=iff(Grave == 1,'Remove the rule or restrict the source to known IPs; use Azure Bastion, JIT or VPN','Restrict the source or publish through Application Gateway or Front Door with WAF'), Evidencia=strcat(tostring(QtdRegras),' internet Allow rule(s): ',strcat_array(Regras,' | '),'. Associations: ',tostring(Assoc),' (subnets + NICs). Rule configuration, not effective exposure: higher-priority Deny rules, effective NSG, public IP and routes not evaluated.'), ComoCorrigir=iff(Grave == 1,'https://learn.microsoft.com/azure/bastion/bastion-overview','https://learn.microsoft.com/azure/virtual-network/network-security-groups-overview'), Servico='microsoft.network/networksecuritygroups', OwnerPelaTag='', EquipeSugerida='Network'
| extend Criterio=strcat('Local plan criterion: ',Criterio)
| join kind=leftouter (resourcecontainers
| where type =~ 'microsoft.resources/subscriptions'
| project subscriptionId, Subscription=name) on subscriptionId
| extend Fonte='Rede', Subscription=coalesce(Subscription,subscriptionId,'(management group)')
| extend IdItem=strcat(Fonte,'|',tolower(Recurso),'|',tolower(CriterioId))
| extend ResourceGroup=extract(@'(?i)/resourcegroups/([^/]+)',1,Recurso), ConsultaUTC=format_datetime(now(),'yyyy-MM-dd HH:mm'), Status='', Responsavel='', DataConclusao=''
| extend RankOrdenacao=case(Leitura == 'Observado',0,Leitura == 'Conferir',1,2)
| order by RankOrdenacao asc, Acao asc, IdItem asc
| project IdItem, Leitura, SinalFonte, Criterio, Acao, Recurso, Subscription, ResourceGroup, Servico, Fonte, OwnerPelaTag, EquipeSugerida, Evidencia, ComoCorrigir, ConsultaUTC, Status, Responsavel, DataConclusao
| take 1000
```

## consulta-arg-defender

**Defender** - representativa da consulta da grade na 1.0.8; texto estático, não executado. As grades de 1.0.9 a 1.0.15 passaram a incluir campos como SubscriptionId e, no Defender, AssessmentKey quando disponível - veja o CHANGELOG para as diferenças exatas antes de tratar este texto como idêntico byte a byte à consulta publicada.

```kusto
securityresources
| where type =~ 'microsoft.security/assessments'
| where tostring(properties.resourceDetails.Source) in~ ('','Azure') and tostring(properties.status.code) !in~ ('Healthy','NotApplicable')
| extend Sev=tostring(properties.metadata.severity), Remediacao=trim(@'\s+',replace_regex(replace_regex(tostring(properties.metadata.remediationDescription),@'<[^>]+>',' '),@'\s+',' '))
| extend Leitura=iff(tostring(properties.status.code) =~ 'Unhealthy','Observado','Conferir')
| project subscriptionId, Recurso=coalesce(tostring(properties.resourceDetails.Id),tostring(split(tolower(id),'/providers/microsoft.security/assessments/')[0])), CriterioId=strcat('MDC|',tolower(name)), Leitura, SinalFonte=strcat('Native Defender severity: ',iff(isempty(Sev),'not reported',Sev)), Criterio=strcat('Defender for Cloud recommendation with state ',tostring(properties.status.code),'; native severity shown without conversion'), Acao=strcat(tostring(properties.displayName),iff(isnotempty(Remediacao),strcat(': ',substring(Remediacao,0,300)),'')), Evidencia=strcat('Estado=',tostring(properties.status.code),'; cause=',tostring(properties.status.cause)), ComoCorrigir='https://learn.microsoft.com/azure/defender-for-cloud/review-security-recommendations', Servico=tolower(tostring(split(tostring(split(tostring(properties.resourceDetails.Id),'/providers/')[1]),'/')[0])), OwnerPelaTag='', EquipeSugerida='Security'
| join kind=leftouter (resourcecontainers
| where type =~ 'microsoft.resources/subscriptions'
| project subscriptionId, Subscription=name) on subscriptionId
| extend Fonte='Defender', Subscription=coalesce(Subscription,subscriptionId,'(management group)')
| extend IdItem=strcat(Fonte,'|',tolower(Recurso),'|',tolower(CriterioId))
| extend ResourceGroup=extract(@'(?i)/resourcegroups/([^/]+)',1,Recurso), ConsultaUTC=format_datetime(now(),'yyyy-MM-dd HH:mm'), Status='', Responsavel='', DataConclusao=''
| extend RankOrdenacao=case(Leitura == 'Observado',0,Leitura == 'Conferir',1,2), OrdemSinal=case(SinalFonte endswith ': Critical',0,SinalFonte endswith ': High',1,SinalFonte endswith ': Medium',2,SinalFonte endswith ': Low',3,4)
| order by RankOrdenacao asc, OrdemSinal asc, Acao asc, IdItem asc
| project IdItem, Leitura, SinalFonte, Criterio, Acao, Recurso, Subscription, ResourceGroup, Servico, Fonte, OwnerPelaTag, EquipeSugerida, Evidencia, ComoCorrigir, ConsultaUTC, Status, Responsavel, DataConclusao
| take 1000
```

## consulta-arg-planos

**Planos** - representativa da consulta da grade na 1.0.8; texto estático, não executado. As grades de 1.0.9 a 1.0.15 passaram a incluir campos como SubscriptionId e, no Defender, AssessmentKey quando disponível - veja o CHANGELOG para as diferenças exatas antes de tratar este texto como idêntico byte a byte à consulta publicada.

```kusto
securityresources
| where type =~ 'microsoft.security/pricings' and tostring(properties.deprecated) !~ 'true' and tostring(properties.pricingTier) =~ 'Free'
| project subscriptionId, Recurso=strcat('/subscriptions/',subscriptionId), CriterioId=strcat('PLN|',tolower(name)), Leitura='Conferir', SinalFonte=strcat('pricingTier=',tostring(properties.pricingTier)), Criterio='Defender plan on Free in the subscription: does not prove missing coverage', Acao=strcat('Confirm whether plan ',name,' applies to resources in scope and whether coverage comes from another configuration or tool; purchasing decision outside the workbook'), Evidencia=strcat('pricingTier=',tostring(properties.pricingTier),'; resource eligibility, per-resource configuration and other tools not evaluated'), ComoCorrigir='https://learn.microsoft.com/azure/defender-for-cloud/enable-enhanced-security', Servico='microsoft.security/pricings', OwnerPelaTag='', EquipeSugerida='Security'
| extend Criterio=strcat('Local plan criterion: ',Criterio)
| join kind=leftouter (resourcecontainers
| where type =~ 'microsoft.resources/subscriptions'
| project subscriptionId, Subscription=name) on subscriptionId
| extend Fonte='Planos', Subscription=coalesce(Subscription,subscriptionId,'(management group)')
| extend IdItem=strcat(Fonte,'|',tolower(Recurso),'|',tolower(CriterioId))
| extend ResourceGroup=extract(@'(?i)/resourcegroups/([^/]+)',1,Recurso), ConsultaUTC=format_datetime(now(),'yyyy-MM-dd HH:mm'), Status='', Responsavel='', DataConclusao=''
| extend RankOrdenacao=case(Leitura == 'Observado',0,Leitura == 'Conferir',1,2)
| order by RankOrdenacao asc, Acao asc, IdItem asc
| project IdItem, Leitura, SinalFonte, Criterio, Acao, Recurso, Subscription, ResourceGroup, Servico, Fonte, OwnerPelaTag, EquipeSugerida, Evidencia, ComoCorrigir, ConsultaUTC, Status, Responsavel, DataConclusao
| take 1000
```

## consulta-arg-rbac

**RBAC** - representativa da consulta da grade na 1.0.8; texto estático, não executado. As grades de 1.0.9 a 1.0.15 passaram a incluir campos como SubscriptionId e, no Defender, AssessmentKey quando disponível - veja o CHANGELOG para as diferenças exatas antes de tratar este texto como idêntico byte a byte à consulta publicada.

```kusto
authorizationresources
| where type =~ 'microsoft.authorization/roleassignments'
| extend RoleId=tolower(tostring(split(tostring(properties.roleDefinitionId),'/')[-1]))
| where RoleId in ('8e3af657-a8ff-443c-a75c-2fe8c4bcb635','b24988ac-6180-42a0-ab88-20f7382dd24c','18d7d88d-d35e-4fb5-a5c3-7773c20a72d9','f58310d9-a9f6-439a-9e8d-f62e7b41a168','a8889054-8d42-49c9-bc1c-52486c10e7cd')
| extend Papel=case(RoleId == '8e3af657-a8ff-443c-a75c-2fe8c4bcb635','Owner',RoleId == 'b24988ac-6180-42a0-ab88-20f7382dd24c','Contributor',RoleId == '18d7d88d-d35e-4fb5-a5c3-7773c20a72d9','User Access Administrator',RoleId == 'f58310d9-a9f6-439a-9e8d-f62e7b41a168','Role Based Access Control Administrator',RoleId == 'a8889054-8d42-49c9-bc1c-52486c10e7cd','Reservations Administrator',RoleId), Criada=tostring(properties.createdOn), CriadaPor=tostring(properties.createdBy)
| project subscriptionId, Recurso=tostring(properties.scope), CriterioId=strcat('RBAC|',Papel), Chave=tolower(name), Leitura='Observado', SinalFonte=strcat('Assigned role: ',Papel), Criterio='Privileged role assignment', Acao=strcat('Review the assignment ',Papel,': confirm holder, need and scope; use PIM and remove what is not recognized'), Evidencia=strcat('Assignee=',tostring(properties.principalType),': ',tostring(properties.principalId),'; created on=',Criada,'; author (createdBy)=',iff(isempty(CriadaPor),'not exposed',CriadaPor)), ComoCorrigir='https://learn.microsoft.com/azure/role-based-access-control/best-practices', Servico='microsoft.authorization/roleassignments', OwnerPelaTag='', EquipeSugerida='Identidade'
| extend Criterio=strcat('Local plan criterion: ',Criterio)
| join kind=leftouter (resourcecontainers
| where type =~ 'microsoft.resources/subscriptions'
| project subscriptionId, Subscription=name) on subscriptionId
| extend Fonte='RBAC', Subscription=coalesce(Subscription,subscriptionId,'(management group)')
| extend IdItem=strcat(Fonte,'|',tolower(Recurso),'|',tolower(CriterioId),'|',Chave)
| extend ResourceGroup=extract(@'(?i)/resourcegroups/([^/]+)',1,Recurso), ConsultaUTC=format_datetime(now(),'yyyy-MM-dd HH:mm'), Status='', Responsavel='', DataConclusao=''
| extend RankOrdenacao=case(Leitura == 'Observado',0,Leitura == 'Conferir',1,2)
| order by RankOrdenacao asc, Acao asc, IdItem asc
| project IdItem, Leitura, SinalFonte, Criterio, Acao, Recurso, Subscription, ResourceGroup, Servico, Fonte, OwnerPelaTag, EquipeSugerida, Evidencia, ComoCorrigir, ConsultaUTC, Status, Responsavel, DataConclusao
| take 1000
```

## consulta-arg-policy

**Policy** - representativa da consulta da grade na 1.0.8; texto estático, não executado. As grades de 1.0.9 a 1.0.15 passaram a incluir campos como SubscriptionId e, no Defender, AssessmentKey quando disponível - veja o CHANGELOG para as diferenças exatas antes de tratar este texto como idêntico byte a byte à consulta publicada.

```kusto
policyresources
| where type =~ 'microsoft.policyinsights/policystates' and tostring(properties.isDeleted) !~ 'true'
| extend Recurso=tolower(tostring(properties.resourceId)), Assignment=tolower(tostring(properties.policyAssignmentId)), Definition=tolower(tostring(properties.policyDefinitionId)), Ref=tostring(properties.policyDefinitionReferenceId), Snapshot=todatetime(properties.timestamp)
| summarize arg_max(Snapshot,*) by Recurso, Assignment, Definition, Ref
| where tostring(properties.complianceState) =~ 'NonCompliant'
| join kind=leftouter (policyresources
| where type =~ 'microsoft.authorization/policyassignments'
| project Assignment=tolower(id), NomeAtribuicao=trim(' ',tostring(split(tostring(properties.displayName),' (subscription:')[0]))) on Assignment
| extend CriterioId=strcat('POL|',tostring(split(Definition,'/')[-1]),'|',tolower(Ref)), Nome=case(isempty(NomeAtribuicao),iff(isnotempty(Ref),Ref,tostring(properties.policyDefinitionName)),isempty(Ref),NomeAtribuicao,strcat(NomeAtribuicao,' › ',Ref))
| summarize Atribuicoes=make_set(Assignment,10), Nome=take_any(Nome), Efeito=take_any(tostring(properties.policyDefinitionAction)), Tipo=take_any(tostring(properties.resourceType)) by subscriptionId, Recurso, CriterioId
| project subscriptionId, Recurso, CriterioId, Leitura='Observado', SinalFonte=strcat('complianceState=NonCompliant; effect=',Efeito), Criterio='Azure Policy compliance state: NonCompliant', Acao=strcat('Fix the resource to comply with policy ',Nome,' or record a justified exemption'), Evidencia=strcat('Efeito=',Efeito,'; assignments=',strcat_array(Atribuicoes,', ')), ComoCorrigir='https://learn.microsoft.com/azure/governance/policy/how-to/remediate-resources', Servico=tolower(Tipo), OwnerPelaTag='', EquipeSugerida='Governance'
| extend Criterio=strcat('Local plan criterion: ',Criterio)
| join kind=leftouter (resourcecontainers
| where type =~ 'microsoft.resources/subscriptions'
| project subscriptionId, Subscription=name) on subscriptionId
| extend Fonte='Policy', Subscription=coalesce(Subscription,subscriptionId,'(management group)')
| extend IdItem=strcat(Fonte,'|',tolower(Recurso),'|',tolower(CriterioId))
| extend ResourceGroup=extract(@'(?i)/resourcegroups/([^/]+)',1,Recurso), ConsultaUTC=format_datetime(now(),'yyyy-MM-dd HH:mm'), Status='', Responsavel='', DataConclusao=''
| extend RankOrdenacao=case(Leitura == 'Observado',0,Leitura == 'Conferir',1,2)
| order by RankOrdenacao asc, Acao asc, IdItem asc
| project IdItem, Leitura, SinalFonte, Criterio, Acao, Recurso, Subscription, ResourceGroup, Servico, Fonte, OwnerPelaTag, EquipeSugerida, Evidencia, ComoCorrigir, ConsultaUTC, Status, Responsavel, DataConclusao
| take 1000
```

## consulta-arg-isencoes

**Isenções** - representativa da consulta da grade na 1.0.8; texto estático, não executado. As grades de 1.0.9 a 1.0.15 passaram a incluir campos como SubscriptionId e, no Defender, AssessmentKey quando disponível - veja o CHANGELOG para as diferenças exatas antes de tratar este texto como idêntico byte a byte à consulta publicada.

```kusto
policyresources
| where type =~ 'microsoft.authorization/policyexemptions' and (isempty(tostring(properties.expiresOn)) or todatetime(properties.expiresOn) > now())
| project subscriptionId, Chave=tolower(id), Recurso=tostring(split(tolower(id),'/providers/microsoft.authorization/policyexemptions/')[0]), CriterioId='ISEN|REVISAR', Leitura='Observado', SinalFonte=iff(isempty(tostring(properties.expiresOn)),'Active exemption without an expiration date','Active exemption with an expiration date'), Criterio='Active policy exemption', Acao='Review the exemption: confirm author, justification and expiration; remove unrecognized ones', Evidencia=strcat('Exemption=',name,'; category=',tostring(properties.exemptionCategory),'; expires on=',iff(isempty(tostring(properties.expiresOn)),'no expiration',tostring(properties.expiresOn)),'; created on=',tostring(systemData.createdAt)), ComoCorrigir='https://learn.microsoft.com/azure/governance/policy/concepts/exemption-structure', Servico='microsoft.authorization/policyexemptions', OwnerPelaTag='', EquipeSugerida='Governance'
| extend Criterio=strcat('Local plan criterion: ',Criterio)
| join kind=leftouter (resourcecontainers
| where type =~ 'microsoft.resources/subscriptions'
| project subscriptionId, Subscription=name) on subscriptionId
| extend Fonte='Isenções', Subscription=coalesce(Subscription,subscriptionId,'(management group)')
| extend IdItem=strcat(Fonte,'|',tolower(Recurso),'|',tolower(CriterioId),'|',Chave)
| extend ResourceGroup=extract(@'(?i)/resourcegroups/([^/]+)',1,Recurso), ConsultaUTC=format_datetime(now(),'yyyy-MM-dd HH:mm'), Status='', Responsavel='', DataConclusao=''
| extend RankOrdenacao=case(Leitura == 'Observado',0,Leitura == 'Conferir',1,2)
| order by RankOrdenacao asc, Acao asc, IdItem asc
| project IdItem, Leitura, SinalFonte, Criterio, Acao, Recurso, Subscription, ResourceGroup, Servico, Fonte, OwnerPelaTag, EquipeSugerida, Evidencia, ComoCorrigir, ConsultaUTC, Status, Responsavel, DataConclusao
| take 1000
```

## consulta-arg-advisor

**Advisor** - representativa da consulta da grade na 1.0.8; texto estático, não executado. As grades de 1.0.9 a 1.0.15 passaram a incluir campos como SubscriptionId e, no Defender, AssessmentKey quando disponível - veja o CHANGELOG para as diferenças exatas antes de tratar este texto como idêntico byte a byte à consulta publicada.

```kusto
advisorresources
| where type =~ 'microsoft.advisor/recommendations'
| extend Estado=tostring(properties.recommendationStatus), Categoria=tostring(properties.category)
| where Estado !in~ ('Completed','Dismissed','Postponed')
| extend Seguranca=Categoria =~ 'Security', Aposentadoria=tostring(properties.extendedProperties.recommendationSubCategory) =~ 'ServiceUpgradeAndRetirement'
| extend Leitura=iff(Seguranca,'Ver Defender','Observado')
| project subscriptionId, Recurso=coalesce(tostring(properties.resourceMetadata.resourceId),tostring(split(tolower(id),'/providers/microsoft.advisor/recommendations/')[0])), CriterioId=strcat('ADV|',tolower(tostring(properties.recommendationTypeId))), Chave=tolower(name), Leitura, SinalFonte=strcat('Native Advisor impact: ',iff(isempty(tostring(properties.impact)),'not reported',tostring(properties.impact))), Criterio=case(Seguranca,'Advisor Security: check in Defender for Cloud; it may repeat a Defender recommendation (no deduplication)',Aposentadoria,'Advisor: service upgrade or retirement',strcat('Advisor ',Categoria)), Acao=iff(Seguranca,'Check the corresponding recommendation in Defender for Cloud',strcat('Apply the Advisor recommendation: ',coalesce(tostring(properties.shortDescription.solution),tostring(properties.shortDescription.problem)))), Evidencia=strcat('Categoria=',Categoria,'; impact=',tostring(properties.impact)), ComoCorrigir='https://learn.microsoft.com/azure/advisor/advisor-overview', Servico=tolower(tostring(properties.impactedField)), OwnerPelaTag='', EquipeSugerida='Platform'
| extend Criterio=strcat('Local plan criterion (Advisor impact is not severity): ',Criterio)
| join kind=leftouter (resourcecontainers
| where type =~ 'microsoft.resources/subscriptions'
| project subscriptionId, Subscription=name) on subscriptionId
| extend Fonte='Advisor', Subscription=coalesce(Subscription,subscriptionId,'(management group)')
| extend IdItem=strcat(Fonte,'|',tolower(Recurso),'|',tolower(CriterioId),'|',Chave)
| extend ResourceGroup=extract(@'(?i)/resourcegroups/([^/]+)',1,Recurso), ConsultaUTC=format_datetime(now(),'yyyy-MM-dd HH:mm'), Status='', Responsavel='', DataConclusao=''
| extend RankOrdenacao=case(Leitura == 'Observado',0,Leitura == 'Conferir',1,2), OrdemSinal=case(SinalFonte endswith ': High',0,SinalFonte endswith ': Medium',1,SinalFonte endswith ': Low',2,3)
| order by RankOrdenacao asc, OrdemSinal asc, Acao asc, IdItem asc
| project IdItem, Leitura, SinalFonte, Criterio, Acao, Recurso, Subscription, ResourceGroup, Servico, Fonte, OwnerPelaTag, EquipeSugerida, Evidencia, ComoCorrigir, ConsultaUTC, Status, Responsavel, DataConclusao
| take 1000
```

## consulta-arg-guardrails

**Guardrails** - representativa da consulta da grade na 1.0.8; texto estático, não executado. As grades de 1.0.9 a 1.0.15 passaram a incluir campos como SubscriptionId e, no Defender, AssessmentKey quando disponível - veja o CHANGELOG para as diferenças exatas antes de tratar este texto como idêntico byte a byte à consulta publicada.

```kusto
resourcecontainers
| where type =~ 'microsoft.resources/subscriptions' and tostring(properties.state) !in~ ('Disabled','Deleted')
| project type, subscriptionId, id, name, properties
| union ( resources
| where type =~ 'microsoft.insights/activitylogalerts' and tostring(properties.enabled) !~ 'false'
| extend Cond=tolower(tostring(properties.condition))
| where Cond contains 'operationname' and Cond contains 'microsoft.authorization/roleassignments/write'
| project type, subscriptionId, id, name, properties )
| extend IsSub=type =~ 'microsoft.resources/subscriptions'
| extend ScopeItems=iff(IsSub,pack_array('GRD|ALERTA','GRD|DENY'),properties.scopes), AG=coalesce(array_length(properties.actions.actionGroups),0), Recurso=id, Subscription=name
| mv-expand ScopeItem=ScopeItems limit 2000
| extend ScopeText=tolower(tostring(ScopeItem))
| extend ScopeText=iff(ScopeText startswith '/',ScopeText,strcat('/',ScopeText))
| where IsSub or ScopeText matches regex @'^/subscriptions/[^/]+/?$'
| extend subscriptionId=iff(IsSub,tolower(subscriptionId),tostring(split(ScopeText,'/')[2])), CheckId=iff(IsSub,tostring(ScopeItem),'GRD|ALERTA'), SubRank=iff(IsSub,1,0)
| summarize arg_max(SubRank,Recurso,Subscription), AlertasOp=countif(not(IsSub)), AlertasComAG=countif(not(IsSub) and AG > 0) by subscriptionId, CheckId
| where SubRank == 1 and isnotempty(subscriptionId)
| join kind=leftouter ( policyresources
| where type in~ ('microsoft.authorization/policyassignments','microsoft.policyinsights/policystates')
| extend IsAssignment=type =~ 'microsoft.authorization/policyassignments'
| where IsAssignment or tostring(properties.policyDefinitionAction) in~ ('deny','denyaction')
| extend Assignment=iff(IsAssignment,tolower(id),tolower(tostring(properties.policyAssignmentId))), StateSub=iff(IsAssignment,'',tolower(subscriptionId)), Enf=tostring(properties.enforcementMode)
| where (IsAssignment and isnotempty(Assignment)) or isnotempty(StateSub)
| summarize StateSubs=make_set(StateSub,1048576), PolicyStates=countif(not(IsAssignment)), IsDefault=countif(IsAssignment and Enf =~ 'Default'), IsDNE=countif(IsAssignment and Enf =~ 'DoNotEnforce'), IsOther=countif(IsAssignment and Enf !in~ ('Default','DoNotEnforce')) by Assignment
| where PolicyStates > 0
| extend Offsets=range(0,array_length(StateSubs) - 1,2000)
| mv-expand Offset=Offsets limit 2000
| extend StateChunk=array_slice(StateSubs,tolong(Offset),tolong(Offset) + 1999)
| mv-expand ExpandedSub=StateChunk limit 2000
| extend StateSub=tostring(ExpandedSub)
| where isnotempty(StateSub)
| extend DefaultOnly=IsDefault > 0 and IsDNE == 0 and IsOther == 0, DNEOnly=IsDNE > 0 and IsDefault == 0 and IsOther == 0
| summarize DenyAtrib=countif(isnotempty(Assignment)), DenyEnf=countif(DefaultOnly), DenyDNE=countif(DNEOnly), DenySemId=countif(isempty(Assignment)) by subscriptionId=StateSub ) on subscriptionId
| extend DenyAtrib=coalesce(DenyAtrib,long(0)), DenyEnf=coalesce(DenyEnf,long(0)), DenyDNE=coalesce(DenyDNE,long(0)), DenySemId=coalesce(DenySemId,long(0))
| extend DenyDesc=DenyAtrib - DenyEnf - DenyDNE
| extend Emit=(CheckId == 'GRD|ALERTA' and AlertasComAG == 0) or (CheckId == 'GRD|DENY' and DenyEnf == 0)
| extend IsAlert=CheckId == 'GRD|ALERTA'
| extend Leitura=iff(IsAlert,iff(AlertasOp > 0,'Observado','Conferir'),iff(DenyDNE > 0 and DenyDesc == 0 and DenySemId == 0,'Observado','Conferir')), Criterio=iff(IsAlert,iff(AlertasOp > 0,'Alerta do log de atividades para Microsoft.Authorization/roleAssignments/write sem action group','Nenhum alerta visível para Microsoft.Authorization/roleAssignments/write com action group neste escopo'),case(DenySemId > 0,'Avaliações Deny/DenyAction sem ID de atribuição: enforcement não comprovado',DenyAtrib == 0,'Nenhuma avaliação com efeito Deny visível: efeito parametrizado, escopo ou ausência de recursos avaliados podem ocultar atribuições',DenyDesc == 0,'Atribuições com efeito Deny apenas em enforcementMode DoNotEnforce (não bloqueiam)','Atribuições com efeito Deny e enforcementMode desconhecido ou não comprovado neste escopo')), Acao=iff(IsAlert,iff(AlertasOp > 0,'Associe um action group ao alerta existente e confirme os receptores','Confirme se há alerta para Microsoft.Authorization/roleAssignments/write em outro escopo ou ferramenta; se não houver, avalie criar um com action group'),'Confirme no Azure Policy se as atribuições Deny exigidas estão com enforcementMode Default; DoNotEnforce avalia, mas não bloqueia'), ComoCorrigir=iff(IsAlert,'https://learn.microsoft.com/azure/azure-monitor/alerts/activity-log-alerts','https://learn.microsoft.com/azure/governance/policy/concepts/assignment-structure'), SinalFonte=iff(IsAlert,strcat('Alertas com a operação=',tostring(AlertasOp),'; com action group=',tostring(AlertasComAG)),strcat('Atribuições Deny avaliadas=',tostring(DenyAtrib),'; Default=',tostring(DenyEnf),'; DoNotEnforce=',tostring(DenyDNE),'; modo desconhecido=',tostring(DenyDesc),'; evidência Deny/DenyAction sem ID de atribuição=',iff(DenySemId > 0,'1','0')))
| project Emit, subscriptionId, Subscription, Recurso, CriterioId=CheckId, Leitura, SinalFonte, Criterio, Acao, Evidencia=strcat(SinalFonte,'; receptores do action group, alertas em management group/resource group e atribuições fora do recorte não verificados'), ComoCorrigir, Servico='microsoft.resources/subscriptions', OwnerPelaTag='', EquipeSugerida='Segurança'
| extend Criterio=strcat('Critério local do plano: ',Criterio)
| where Emit
| extend Fonte='Guardrails', Subscription=coalesce(Subscription,subscriptionId,'(management group)')
| extend IdItem=strcat(Fonte,'|',tolower(Recurso),'|',tolower(CriterioId))
| extend ResourceGroup=extract(@'(?i)/resourcegroups/([^/]+)',1,Recurso), ConsultaUTC=format_datetime(now(),'yyyy-MM-dd HH:mm'), Status='', Responsavel='', DataConclusao=''
| extend RankOrdenacao=case(Leitura == 'Observado',0,Leitura == 'Conferir',1,2)
| order by RankOrdenacao asc, Acao asc, IdItem asc
| project IdItem, Leitura, SinalFonte, Criterio, Acao, Recurso, Subscription, ResourceGroup, Servico, Fonte, OwnerPelaTag, EquipeSugerida, Evidencia, ComoCorrigir, ConsultaUTC, Status, Responsavel, DataConclusao
| take 1000
```
