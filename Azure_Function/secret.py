from azure.identity import DefaultAzureCredential
from azure.keyvault.secrets import SecretClient

def get_secret(secret_name: str) -> str:
    key_vault_url = "https://keyvault089786.vault.azure.net/"

    credential = DefaultAzureCredential()
    client = SecretClient(
        vault_url=key_vault_url,
        credential=credential
    )

    secret = client.get_secret(secret_name)
    return secret.value
