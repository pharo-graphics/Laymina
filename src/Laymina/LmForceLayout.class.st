"
I lay out a level by simulating a physical system: nodes repel each other, each edge is a spring, a weak gravity keeps the drawing together, and the motion is damped while the system cools down. After a fixed number of steps, the positions are the layout. See `LmLayout` for what all layouts share.

```
      a <---> b        nodes repel each other (<--->)
       \     /         edges are springs (\/\/)
        \/\/\          a weak gravity pulls toward the
          c            center; after the steps, where
                       the nodes rest is the layout
```

## Examples

```
LmForceLayout exampleCollectionHierarchy.
LmForceLayoutStepper exampleTenSteps
```

`LmBlocGraphBuilder exampleForce` and `LmBlocGraphBuilder exampleForceLarge` (package `Laymina-Bloc`) show the drawings.

## Design Rationale

- **Components apart.** Each connected component is simulated alone and the results are put side by side by an `LmComponentPacker`, so unrelated parts neither push each other away nor drift to the border.
- **Deterministic.** Start positions come from `initialLayout`, by default an `LmRandomLayout` seeded with its own `seed`: the same graph and parameters always give the same drawing.
- **The start is a layout.** Any layout can give the start positions (Roassal's initial layout): starting from a circle or a tree with a low `alpha` refines that drawing instead of making a new one.
- **A fixed number of steps.** The simulation stops after `iterations` steps instead of waiting for a stable state, so its cost is known in advance.
- **Hubs stay stable.** As in d3-force, a spring is weakened by the degree of its least connected end, and its pull is shared so that the more connected end moves less: a node with a hundred springs does not get a hundred full pulls per step.
- **Stepping.** `stepperOn:` answers an `LmForceLayoutStepper` that advances one step at a time and answers a placement after each one, the basis for showing the simulation live; `place:` runs it to the end.
- **Limits.** Repulsion treats nodes as points: sizes only enter through the rest length of springs and the size of the start square, so large nodes may overlap unless collision is on: `collisionStrength:` (0 by default) pushes overlapping boxes apart after each step, along the axis where they overlap least, `collisionPadding:` apart, and removes the overlaps left at the end (d3's forceCollide, on boxes instead of circles; nodes are swept by their left border, no quadtree). Loops and parallel edges are ignored by the simulation and drawn by the router.

## Usage

1. Users create me (`LmForceLayout new`), set parameters and give me to a container with `LmNodeContainer>>layout:`.
2. My parameters, described by `parameters`:
	- `initialLayout` (an `LmRandomLayout`): places the nodes before the first step.
	- `iterations` (300): number of steps.
	- `alpha` (1): starting temperature, how far nodes may move at first.
	- `springLength` (40): rest distance between the borders of two connected nodes.
	- `springStrength` (0.5): how strongly a spring pulls back to its rest length.
	- `charge` (100): strength of the repulsion between two nodes.
	- `gravity` (0.05): pull of every node toward the mean position of its component.
	- `friction` (0.6): part of the velocity kept from one step to the next.
	- `theta` (0.8): accuracy of the repulsion; 0 computes every pair exactly, larger values approximate distant groups more.
3. I keep no state between two calls of `place:`: the simulation state lives in the stepper. `seed:` and `random:` are deprecated: they configure a random `initialLayout`.

## Implementation Notes

The computation of `LmForceLayoutStepper`, for one component of n nodes:

1. **Start**: `initialLayout` places the component, and its centers are the start positions (by default random centers in a square, see `LmRandomLayout`). The temperature starts at `alpha` and is multiplied at each step by a decay chosen so that it reaches a thousandth of it after `iterations` steps.
2. **Each step** sums three forces on every node:
	- *Repulsion* (`addRepulsionTo:`): a fresh `LmPointQuadTree` of the current centers is built, each cell knowing its mass and center of mass. Seen from a node, a cell whose size divided by its distance is below `theta` acts as one body; otherwise its sub-cells are opened (Barnes-Hut). A body of mass m at offset d pushes with `charge` × m × d / |d|², so the force decreases as 1/distance; distances under 1 count as 1.
	- *Springs* (`addSpringsTo:`): each connection pulls or pushes its ends toward a rest length of `springLength` plus half the diagonal of each node, with Hooke's law scaled by `springStrength`, divided by the smaller degree of its ends and shared in proportion to the degrees.
	- *Gravity* (`addGravityTo:`): each node is pulled toward the mean center by `gravity` times its distance.
3. **Integration** (`step`): the new velocity is (velocity + force × `alpha`) × `friction`, and the center moves by the velocity. Then `alpha` decays.
4. **Result** (`placement`): the final centers; `LmComponentPacker` then puts the components side by side.

Costs: building the quadtree and querying it costs about n log n per step, springs cost the number of edges, so a run costs about `iterations` × (n log n + edges). Two thousand nodes take about a second and a half.

References: P. Eades, A heuristic for graph drawing, 1984 (springs); T. Fruchterman, E. Reingold, Graph drawing by force-directed placement, 1991 (repulsion and cooling); J. Barnes, P. Hut, A hierarchical O(N log N) force-calculation algorithm, 1986; M. Bostock, d3-force (degree-weighted springs).

## Invariants and Assumptions

- Every node of the level gets a center; components never overlap after packing.
- Two runs with the same graph and parameters give the same positions, as long as the initial layout does.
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
		'initialLayout',
		'alpha',
		'collisionStrength',
		'collisionPadding',
		'previousAlpha'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmForceLayout class >> description [

	^ 'Simulates a physical system for a fixed number of steps: nodes repel each other, each edge is a spring with a rest length, a weak gravity pulls toward the middle, and the motion is damped and cools down. Each connected component is simulated alone, then the components are put side by side. The same seed gives the same drawing.'
]

{ #category : 'instances' }
LmForceLayout class >> instanceFromCircle [
	"A force layout refining a circle: it starts from the nodes on a circle, at a low temperature, so that the drawing stays close to it."

	<sampleInstance>
	^ self new
		  initialLayout: LmCircleLayout new;
		  alpha: 0.2;
		  yourself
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

{ #category : 'instances' }
LmForceLayout class >> instanceWithCollision [
	"A force layout whose nodes do not overlap, however large they are."

	<sampleInstance>
	^ self new
		  collisionStrength: 0.7;
		  collisionPadding: 4;
		  yourself
]

{ #category : 'describing' }
LmForceLayout class >> layoutName [

	^ 'Force'
]

{ #category : 'describing' }
LmForceLayout class >> parametersOn: aBuilder [

	super parametersOn: aBuilder.
	(aBuilder layout: #initialLayout)
		label: 'Initial layout';
		default: LmRandomLayout new;
		help: 'Gives the start positions of the simulation: random by default, or another layout to start from and refine.'.
	(aBuilder number: #iterations)
		label: 'Iterations';
		default: 300;
		minimum: 0;
		help: 'Number of simulation steps; the motion cools down to almost nothing at the last one.'.
	(aBuilder number: #alpha)
		label: 'Alpha';
		default: 1;
		minimum: 0;
		maximum: 1;
		help: 'Starting temperature: how far nodes may move at first. A low alpha keeps the drawing close to the initial layout.'.
	(aBuilder number: #springLength)
		label: 'Spring length';
		default: 40;
		minimum: 0;
		help: 'Space wanted between the borders of two connected nodes.'.
	(aBuilder number: #springStrength)
		label: 'Spring strength';
		default: 0.5;
		minimum: 0;
		maximum: 1;
		help: 'How fast a spring brings its nodes back to the spring length.'.
	(aBuilder number: #charge)
		label: 'Charge';
		default: 100;
		minimum: 0;
		help: 'How strongly nodes push each other away.'.
	(aBuilder number: #gravity)
		label: 'Gravity';
		default: 0.05;
		minimum: 0;
		maximum: 1;
		help: 'How strongly nodes are pulled toward the center of their component.'.
	(aBuilder number: #friction)
		label: 'Friction';
		default: 0.6;
		minimum: 0;
		maximum: 1;
		help: 'Part of its speed a node keeps from one step to the next.'.
	(aBuilder number: #theta)
		label: 'Theta';
		default: 0.8;
		minimum: 0;
		help:
			'Barnes-Hut accuracy: a group of distant nodes counts as one when its size divided by its distance is below theta; 0 is exact and slow.'.
	(aBuilder number: #collisionStrength)
		label: 'Collision';
		default: 0.7;
		minimum: 0;
		maximum: 1;
		help:
			'How strongly overlapping nodes are pushed apart at each step, their boxes counted (d3''s forceCollide); 0 for none, 0.7 by default. When on, overlaps left at the end are removed.'.
	(aBuilder number: #collisionPadding)
		label: 'Collision padding';
		default: 0;
		minimum: 0;
		help: 'Smallest space kept between two nodes when collision is on.'.
	(aBuilder number: #previousAlpha)
		label: 'Alpha from a previous result';
		default: 0.3;
		minimum: 0;
		help: 'Starting temperature when laying out from a previous result (computeLayoutFrom:): lower keeps the kept nodes closer to where they were.'
]

{ #category : 'samples' }
LmForceLayout class >> sampleGrid [

	<layoutSample>
	^ self gridSample
]

{ #category : 'samples' }
LmForceLayout class >> sampleLargeGraph [

	<layoutSample>
	^ self largeSample
		  parameters: {
			  (#springLength -> 15).
			  (#charge -> 60) };
		  yourself
]

{ #category : 'samples' }
LmForceLayout class >> sampleMonticello [

	<layoutSample>
	^ self monticelloSample
]

{ #category : 'samples' }
LmForceLayout class >> sampleNestedBoxes [
	<layoutSample>
	^ self nestedSample
]

{ #category : 'samples' }
LmForceLayout class >> samplePackages [

	<layoutSample>
	^ self packagesSample
]

{ #category : 'samples' }
LmForceLayout class >> sampleRing [

	<layoutSample>
	^ self ringSample
]

{ #category : 'samples' }
LmForceLayout class >> sampleTwoClusters [

	<layoutSample>
	^ self twoClustersSample
]

{ #category : 'samples' }
LmForceLayout class >> sampleTwoClustersOrthogonal [

	<layoutSample>
	^ self twoClustersSample
		  name: 'Two clusters, orthogonal edges';
		  description:
			  'The two clusters with orthogonal edges that go around the nodes in their way: each edge leaves its node through the middle of a side and keeps a margin from the other nodes.';
		  graphParameters: { (#router -> LmOrthoRouter new) };
		  yourself
]

{ #category : 'simulating' }
LmForceLayout >> addBoundaryForcesTo: aDictionary at: aDictionaryOfCenters in: aLevel [
	"Hook of the simulation: add to the force of each node of aLevel (aDictionary) the force keeping it in my area, given the current centers. I have no boundary."

	
]

{ #category : 'accessing' }
LmForceLayout >> alpha [

	^ alpha
]

{ #category : 'accessing' }
LmForceLayout >> alpha: aNumber [

	alpha := aNumber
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
LmForceLayout >> collisionPadding [

	^ collisionPadding ifNil: [ 0 ]
]

{ #category : 'accessing' }
LmForceLayout >> collisionPadding: aNumber [
	"Keep at least aNumber between two nodes when collision is on."

	collisionPadding := aNumber
]

{ #category : 'accessing' }
LmForceLayout >> collisionStrength [

	^ collisionStrength ifNil: [ 0.7 ]
]

{ #category : 'accessing' }
LmForceLayout >> collisionStrength: aNumber [
	"Push overlapping nodes apart by this share of their overlap at each step, from 0 (no collision) to 1 (default 0.7); once the simulation ends, overlaps left are removed (d3's forceCollide, on boxes). Collision costs about 10% of the run on 400 nodes."

	collisionStrength := aNumber
]

{ #category : 'simulating' }
LmForceLayout >> constrainCenters: aDictionaryOfCenters in: aLevel [
	"Hook of the simulation: move the centers of the nodes of aLevel back into my area after each step. I have no boundary."

	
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

{ #category : 'accessing' }
LmForceLayout >> initialLayout [

	^ initialLayout
]

{ #category : 'accessing' }
LmForceLayout >> initialLayout: aLayout [

	initialLayout := aLayout
]

{ #category : 'initialization' }
LmForceLayout >> initialize [

	super initialize.
	initialLayout := LmRandomLayout new.
	iterations := 300.
	alpha := 1.
	springLength := 40.
	springStrength := 0.5.
	charge := 100.
	gravity := 0.05.
	friction := 0.6.
	theta := 0.8
]

{ #category : 'accessing' }
LmForceLayout >> iterations [

	^ iterations
]

{ #category : 'accessing' }
LmForceLayout >> iterations: anInteger [

	iterations := anInteger
]

{ #category : 'placing' }
LmForceLayout >> place: aLevel [

	^ LmComponentPacker new place: aLevel componentsWith: [ :each |
		  (self stepperOn: each)
			  run;
			  placement ]
]

{ #category : 'accessing' }
LmForceLayout >> previousAlpha [

	^ previousAlpha ifNil: [ 0.3 ]
]

{ #category : 'accessing' }
LmForceLayout >> previousAlpha: aNumber [
	"Start the simulation at this temperature instead of alpha when laying out from a previous result (default 0.3), so that kept nodes move little while new ones still settle."

	previousAlpha := aNumber
]

{ #category : 'deprecated' }
LmForceLayout >> random: aRandom [

	self
		deprecated:
		'The start positions come from the initial layout: give the generator to an LmRandomLayout given with #initialLayout:.'
		on: '2026-11-28'
		in: #Pharo15.
	initialLayout random: aRandom
]

{ #category : 'randomness' }
LmForceLayout >> reseed [
	"Start from another initial placement next time."

	initialLayout reseed
]

{ #category : 'deprecated' }
LmForceLayout >> seed: anInteger [

	self
		deprecated: 'The start positions come from the initial layout: set the seed of an LmRandomLayout given with #initialLayout:.'
		on: '2026-11-28'
		in: #Pharo15.
	initialLayout seed: anInteger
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
