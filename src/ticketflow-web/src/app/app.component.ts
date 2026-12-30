import { Component, OnInit } from '@angular/core';
import { CommonModule } from '@angular/common';

interface RuntimeConfig {
  environment: string;
  slot: string;
  bannerText: string;
}

interface EventItem {
  id: number;
  title: string;
  category: string;
  priceUsd: number;
  availableSeats: number;
}

@Component({
  selector: 'app-root',
  standalone: true,
  imports: [CommonModule],
  template: `
    <main style="max-width: 820px; margin: 0 auto;">
      <header class="card">
        <div style="display:flex; justify-content:space-between; align-items:center;">
          <h1 style="margin:0;">TicketFlow</h1>
          <span class="badge" [ngClass]="'badge-' + config.slot">
            {{ config.environment }} · {{ config.slot }}
          </span>
        </div>
        <p style="margin:0.5rem 0 0; color:#94a3b8;">{{ config.bannerText }}</p>
        <p style="margin:0.5rem 0 0; font-size:0.9rem;">
          API Version: <strong>{{ apiVersion }}</strong> | API Slot: <strong>{{ apiSlot }}</strong>
        </p>
      </header>

      <section class="card">
        <h2 style="margin-top:0;">Upcoming Events</h2>
        <p *ngIf="error" style="color:#f87171;">{{ error }}</p>
        <ul *ngIf="!error" style="list-style:none; padding:0;">
          <li *ngFor="let ev of events" style="padding:0.75rem 0; border-bottom:1px solid #334155;">
            <strong>{{ ev.title }}</strong> ({{ ev.category }}) — \${{ ev.priceUsd }} · {{ ev.availableSeats }} seats left
          </li>
        </ul>
      </section>
    </main>
  `
})
export class AppComponent implements OnInit {
  config: RuntimeConfig = { environment: 'local', slot: 'stable', bannerText: 'Loading runtime config...' };
  events: EventItem[] = [];
  apiVersion = 'loading...';
  apiSlot = 'loading...';
  error = '';

  async ngOnInit(): Promise<void> {
    try {
      const cfgRes = await fetch('/assets/config.json', { cache: 'no-store' });
      if (cfgRes.ok) {
        this.config = await cfgRes.json();
      }
      const evRes = await fetch('/api/events', { cache: 'no-store' });
      if (!evRes.ok) {
        this.error = `API error: HTTP ${evRes.status}`;
        return;
      }
      const payload = await evRes.json();
      this.apiVersion = payload.version;
      this.apiSlot = payload.slot;
      this.events = payload.events;
    } catch (e) {
      this.error = `Network error: ${e}`;
    }
  }
}
