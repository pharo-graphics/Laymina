"
I lay out a level by simulating physics: nodes repel each other (`charge`), each connection is a spring wanting `springLength` between the borders of its nodes (`springStrength`), a weak `gravity` keeps the component together, and `friction` damps the motion. The simulation runs for `iterations` steps while cooling down. Each connected component is simulated alone, then components are packed by an `LmComponentPacker`. See `LmLayout` for what all layouts share.

## Examples

```
LmForceLayout exampleCollectionHierarchy.
LmForceLayoutStepper exampleTenSteps
```

## Design Rationale

- Deterministic by default: start positions come from a generator seeded with `seed`, so the same graph gives the same picture. `random:` gives another generator for variety.
- Repulsion uses a Barnes-Hut approximation (`LmPointQuadTree`, accuracy `theta`) so that medium graphs (thousands of nodes) stay fast.
- `stepperOn:` answers an `LmForceLayoutStepper`, which lets a toolkit show the simulation step by step; `place:` simply runs it to the end.

## Usage

Created by users (`LmForceLayout new seed: 7`), used as any `LmLayout`, or asked for a stepper.

## Implementation Notes

- `randomSource` is a block answering the generator of one simulation, so each simulation starts from a fresh seeded generator; it is not a parameter because a generator cannot be edited by a studio.
"
Class {
	#name : 'LmForceLayout',
	#superclass : 'LmLayout',
	#instVars : [
		'iterations',
		'springLength',
		'springStrength',
		'charge',
		'gravity',
		'friction',
		'theta',
		'seed',
		'randomSource'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmForceLayout class >> description [

	^ 'Simulates nodes that repel each other and edges acting as springs, until the motion cools down. Each connected component is simulated alone, then the components are put side by side.'
]

{ #category : 'instances' }
LmForceLayout class >> instanceLongSprings [
	"A force layout keeping 80 between connected nodes, simulated over 500 steps."

	<sampleInstance>
	^ self new
		  springLength: 80;
		  iterations: 500;
		  yourself
]

{ #category : 'describing' }
LmForceLayout class >> layoutName [

	^ 'Force'
]

{ #category : 'describing' }
LmForceLayout class >> parameters [

	^ super parameters , {
		  ((LmParameter number: #iterations)
			   label: 'Iterations';
			   default: 300;
			   minimum: 0;
			   help: 'Number of simulation steps; the motion cools down to almost nothing at the last one.';
			   yourself).
		  ((LmParameter number: #springLength)
			   label: 'Spring length';
			   default: 40;
			   minimum: 0;
			   help: 'Space wanted between the borders of two connected nodes.';
			   yourself).
		  ((LmParameter number: #springStrength)
			   label: 'Spring strength';
			   default: 0.5;
			   minimum: 0;
			   maximum: 1;
			   help: 'How fast a spring brings its nodes back to the spring length.';
			   yourself).
		  ((LmParameter number: #charge)
			   label: 'Charge';
			   default: 100;
			   minimum: 0;
			   help: 'How strongly nodes push each other away.';
			   yourself).
		  ((LmParameter number: #gravity)
			   label: 'Gravity';
			   default: 0.05;
			   minimum: 0;
			   maximum: 1;
			   help: 'How strongly nodes are pulled toward the center of their component.';
			   yourself).
		  ((LmParameter number: #friction)
			   label: 'Friction';
			   default: 0.6;
			   minimum: 0;
			   maximum: 1;
			   help: 'Part of its speed a node keeps from one step to the next.';
			   yourself).
		  ((LmParameter number: #theta)
			   label: 'Theta';
			   default: 0.8;
			   minimum: 0;
			   help:
				   'Barnes-Hut accuracy: a group of distant nodes counts as one when its size divided by its distance is below theta; 0 is exact and slow.';
			   yourself).
		  ((LmParameter number: #seed)
			   label: 'Seed';
			   default: 42;
			   minimum: 0;
			   help: 'Seed of the random start positions: the same seed gives the same layout.';
			   yourself) }
]

{ #category : 'accessing' }
LmForceLayout >> charge [

	^ charge
]

{ #category : 'accessing' }
LmForceLayout >> charge: aNumber [

	charge := aNumber
]

{ #category : 'accessing' }
LmForceLayout >> friction [

	^ friction
]

{ #category : 'accessing' }
LmForceLayout >> friction: aNumber [

	friction := aNumber
]

{ #category : 'accessing' }
LmForceLayout >> gravity [

	^ gravity
]

{ #category : 'accessing' }
LmForceLayout >> gravity: aNumber [

	gravity := aNumber
]

{ #category : 'initialization' }
LmForceLayout >> initialize [

	super initialize.
	randomSource := [ Random seed: seed ]
]

{ #category : 'accessing' }
LmForceLayout >> iterations [

	^ iterations
]

{ #category : 'accessing' }
LmForceLayout >> iterations: anInteger [

	iterations := anInteger
]

{ #category : 'accessing' }
LmForceLayout >> newRandom [
	"Answer the generator of the start positions of one simulation."

	^ randomSource value
]

{ #category : 'placing' }
LmForceLayout >> place: aLevel [

	^ LmComponentPacker new place: aLevel componentsWith: [ :each |
		  (self stepperOn: each)
			  run;
			  placement ]
]

{ #category : 'accessing' }
LmForceLayout >> random: aRandom [
	"Use aRandom for the start positions instead of a generator seeded with my seed; layouts then differ from one run to the next."

	randomSource := [ aRandom ]
]

{ #category : 'accessing' }
LmForceLayout >> seed [

	^ seed
]

{ #category : 'accessing' }
LmForceLayout >> seed: anInteger [

	seed := anInteger
]

{ #category : 'accessing' }
LmForceLayout >> springLength [

	^ springLength
]

{ #category : 'accessing' }
LmForceLayout >> springLength: aNumber [

	springLength := aNumber
]

{ #category : 'accessing' }
LmForceLayout >> springStrength [

	^ springStrength
]

{ #category : 'accessing' }
LmForceLayout >> springStrength: aNumber [

	springStrength := aNumber
]

{ #category : 'placing' }
LmForceLayout >> stepperOn: aLevel [
	"Answer a stepper simulating aLevel from its start positions; send it step, or run, then placement. aLevel should be connected: place: simulates each component on its own."

	^ LmForceLayoutStepper new setLayout: self level: aLevel
]

{ #category : 'accessing' }
LmForceLayout >> theta [

	^ theta
]

{ #category : 'accessing' }
LmForceLayout >> theta: aNumber [

	theta := aNumber
]
