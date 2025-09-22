import requests
import sys
from faker import Faker
from concurrent.futures import ThreadPoolExecutor, as_completed

# Inicializa o gerador de dados falsos
fake = Faker('pt_BR')

def send_request(url):
    """Gera dados falsos e envia uma requisição POST para a URL."""
    payload = {
        'nome': fake.name(),
        'telefone': fake.phone_number(),
        'mensagem': fake.paragraph(nb_sentences=3)
    }
    try:
        response = requests.post(url, data=payload, timeout=10)
        # Retorna o status code para podermos verificar o sucesso
        return response.status_code
    except requests.exceptions.RequestException as e:
        print(f"Erro na requisição: {e}")
        return None

def main():
    if len(sys.argv) < 3:
        print("Uso: python test.py <URL_DA_APLICACAO> <NUMERO_DE_REQUISICOES>")
        print("Exemplo: python test.py http://34.1.2.3:8080/submit 100")
        sys.exit(1)

    target_url = sys.argv[1]
    num_requests = int(sys.argv[2])
    
    print(f"Iniciando teste de estresse em '{target_url}' com {num_requests} requisições...")

    success_count = 0
    error_count = 0

    # Usando ThreadPoolExecutor para enviar requisições em paralelo
    with ThreadPoolExecutor(max_workers=20) as executor:
        # Cria uma lista de 'futures'
        futures = [executor.submit(send_request, target_url) for _ in range(num_requests)]
        
        # Processa os resultados conforme eles são concluídos
        for i, future in enumerate(as_completed(futures)):
            status_code = future.result()
            if status_code == 200:
                success_count += 1
            else:
                error_count += 1
            
            # Imprime o progresso
            print(f"Progresso: {i + 1}/{num_requests} | Sucessos: {success_count} | Erros: {error_count}", end='\r')

    print("\n\nTeste de estresse concluído.")
    print(f"Total de requisições enviadas: {num_requests}")
    print(f"Respostas com sucesso (200 OK): {success_count}")
    print(f"Respostas com erro: {error_count}")

if __name__ == '__main__':
    main()
