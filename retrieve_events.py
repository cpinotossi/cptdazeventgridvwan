#!/usr/bin/env python3
"""
Simple script to retrieve Event Grid events from Azure Service Bus queues.

Usage:
    python retrieve_events.py --queue hub|spoke [--peek] [--count N]

Options:
    --queue     Which queue to read: 'hub' (vWAN events) or 'spoke' (VNet events)
    --peek      Peek messages without removing them (default: consume/delete)
    --count     Number of messages to retrieve (default: 10)

Prerequisites:
    - pip install azure-servicebus azure-identity
    - Azure CLI logged in (uses DefaultAzureCredential)
    - User must have 'Azure Service Bus Data Receiver' role on the namespace
"""

import argparse
import json
import subprocess
from azure.servicebus import ServiceBusClient, ServiceBusReceiveMode
from azure.identity import DefaultAzureCredential


def get_terraform_output(name: str) -> str:
    """Get a Terraform output value."""
    result = subprocess.run(
        f"terraform output -raw {name}",
        shell=True,
        capture_output=True,
        text=True
    )
    return result.stdout.strip()


def get_event_icon(event_type: str) -> str:
    """Return emoji icon based on event type."""
    if 'Delete' in event_type:
        return '🗑️  DELETE'
    elif 'Write' in event_type:
        return '✏️  WRITE'
    elif 'Action' in event_type:
        return '⚡ ACTION'
    return '❓ UNKNOWN'


def retrieve_events(queue_type: str, peek: bool = False, max_count: int = 10):
    """Retrieve events from the specified Service Bus queue."""
    
    # Get configuration from Terraform outputs
    if queue_type == 'hub':
        namespace = get_terraform_output('hub_servicebus_namespace')
        queue_name = get_terraform_output('hub_servicebus_queue')
        print(f"📥 Reading from Hub Queue: {namespace}/{queue_name}")
        print("   (vWAN Hub Connection events)\n")
    else:
        namespace = get_terraform_output('spoke_servicebus_namespace')
        queue_name = get_terraform_output('spoke_servicebus_queue')
        print(f"📥 Reading from Spoke Queue: {namespace}/{queue_name}")
        print("   (VNet events)\n")
    
    # Connect using Azure AD credentials
    credential = DefaultAzureCredential()
    fqdn = f"{namespace}.servicebus.windows.net"
    
    mode = "PEEK (messages will remain in queue)" if peek else "RECEIVE (messages will be deleted)"
    print(f"Mode: {mode}\n")
    print("-" * 60)
    
    with ServiceBusClient(fqdn, credential) as client:
        receive_mode = ServiceBusReceiveMode.PEEK_LOCK if peek else ServiceBusReceiveMode.RECEIVE_AND_DELETE
        
        with client.get_queue_receiver(queue_name, max_wait_time=5, receive_mode=receive_mode) as receiver:
            if peek:
                messages = receiver.peek_messages(max_message_count=max_count)
            else:
                messages = receiver.receive_messages(max_message_count=max_count, max_wait_time=5)
            
            if not messages:
                print("No messages in queue.")
                return
            
            print(f"Found {len(messages)} message(s):\n")
            
            for i, msg in enumerate(messages, 1):
                body = str(msg)
                try:
                    event = json.loads(body)
                    event_type = event.get('eventType', 'N/A')
                    icon = get_event_icon(event_type)
                    subject = event.get('subject', 'N/A')
                    event_time = event.get('eventTime', 'N/A')
                    
                    # Extract resource info from subject
                    parts = subject.split('/')
                    resource_name = parts[-1] if parts else 'N/A'
                    resource_type = parts[-2] if len(parts) > 1 else 'N/A'
                    
                    print(f"[{i}] {icon}")
                    print(f"    Resource: {resource_type}/{resource_name}")
                    print(f"    Time: {event_time}")
                    print(f"    Full Subject: {subject}")
                    print()
                    
                except json.JSONDecodeError:
                    print(f"[{i}] Raw message: {body[:200]}...")
                    print()
            
            # If we received messages (not peek), they are auto-deleted
            if not peek:
                print("-" * 60)
                print(f"✅ {len(messages)} message(s) consumed and removed from queue.")


def main():
    parser = argparse.ArgumentParser(
        description='Retrieve Event Grid events from Azure Service Bus queues.'
    )
    parser.add_argument(
        '--queue', '-q',
        choices=['hub', 'spoke'],
        required=True,
        help="Which queue to read: 'hub' (vWAN events) or 'spoke' (VNet events)"
    )
    parser.add_argument(
        '--peek', '-p',
        action='store_true',
        help='Peek messages without removing them (default: consume/delete)'
    )
    parser.add_argument(
        '--count', '-c',
        type=int,
        default=10,
        help='Number of messages to retrieve (default: 10)'
    )
    
    args = parser.parse_args()
    retrieve_events(args.queue, args.peek, args.count)


if __name__ == '__main__':
    main()
