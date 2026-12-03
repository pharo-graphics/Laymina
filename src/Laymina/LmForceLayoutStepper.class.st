"
I run the simulation of an `LmForceLayout` on one connected level: I hold the center and velocity of each node and the current temperature (`alpha`), and advance one step at a time.

```
   step:  forces (repulsion, springs, gravity) -> velocities
          -> centers move -> velocities damped -> alpha cools
   repeated until alpha is cold:
   alpha  1.0 ****
          0.5 **
          0.0 *          the motion stops, the centers are the layout
```

## Examples

```
LmForceLayoutStepper exampleTenSteps
```

## Design Rationale

- Separating the stepper from the layout lets a toolkit display intermediate placements (`placement` after each `step`), which is the basis of animated force layouts.
- Each step builds a fresh `LmPointQuadTree` of the current positions for the repulsion.
- A layout may add forces and constraints of its own: each step sends it `addBoundaryForcesTo:at:in:` and `constrainCenters:in:` (`LmRectangleForceLayout` keeps its nodes in a rectangle).

## Usage

1. `LmForceLayout>>stepperOn:` creates me at the start positions its initial layout gives.
2. `LmForceLayout>>place:` sends `run` then `placement`; a client may instead send `step` repeatedly and read `placement`.
3. Once `isDone`, `step` does nothing.
"
Class {
	#name : 'LmForceLayoutStepper',
	#superclass : 'Object',
	#instVars : [
		'layout',
		'level',
		'positions',
		'velocities',
		'alpha',
		'decay',
		'stepCount',
		'degrees'
	],
	#category : 'Laymina-Layouts-Force',
	#package : 'Laymina',
	#tag : 'Layouts-Force'
}

{ #category : 'examples' }
LmForceLayoutStepper class >> exampleTenSteps [
	"Inspect the bounds of the placement after the start, after ten steps and at the end: the nodes settle."

	<example>
	| stepper bounds |
	stepper := self instanceCollectionHierarchy.
	bounds := OrderedCollection with: stepper placement bounds.
	10 timesRepeat: [ stepper step ].
	bounds add: stepper placement bounds.
	stepper run.
	bounds add: stepper placement bounds.
	^ bounds inspect
]

{ #category : 'instances' }
LmForceLayoutStepper class >> instanceCollectionHierarchy [
	"A stepper at its random start positions, simulating a small class hierarchy."

	<sampleInstance>
	^ LmForceLayout new stepperOn: LmLevel instanceCollectionHierarchy
]

{ #category : 'private' }
LmForceLayoutStepper >> addGravityTo: aDictionary [
	"Pull every node toward the mean position, which keeps the component together."

	| center |
	center := (positions inject: 0 @ 0 into: [ :sum :each | sum + each ]) / level size.
	positions keysAndValuesDo: [ :node :position |
		aDictionary at: node put: (aDictionary at: node) + (center - position * layout gravity) ]
]

{ #category : 'private' }
LmForceLayoutStepper >> addRepulsionTo: aDictionary [
	"Every node pushes the others away, with a force decreasing with the distance; distant groups are approximated through a Barnes-Hut quadtree."

	| tree charge |
	level size < 2 ifTrue: [ ^ self ].
	tree := LmPointQuadTree containing: positions values.
	positions do: [ :each | tree add: each mass: 1 ].
	charge := layout charge.
	positions keysAndValuesDo: [ :node :position |
		| force |
		force := 0 @ 0.
		tree approximationsAt: position theta: layout theta do: [ :center :mass |
			| delta |
			delta := position - center.
			force := force + (delta * (charge * mass / (delta x squared + delta y squared max: 1))) ].
		aDictionary at: node put: (aDictionary at: node) + force ]
]

{ #category : 'private' }
LmForceLayoutStepper >> addSpringsTo: aDictionary [
	"Each connection pulls or pushes its nodes toward a distance of the spring length between their borders. As in d3-force, a spring is weakened by the degree of its least connected end, and the force is shared so that the more connected end moves less: a hub with a hundred springs does not get a hundred full pulls, which would make the simulation diverge."

	level connections do: [ :each |
		| source target delta distance length force bias |
		source := each key.
		target := each value.
		delta := (positions at: target) - (positions at: source).
		distance := delta r max: 0.01.
		length := layout springLength + ((level extentOf: source) r / 2) + ((level extentOf: target) r / 2).
		force := delta * (distance - length / distance * layout springStrength / ((degrees at: source) min: (degrees at: target))).
		bias := (degrees at: source) / ((degrees at: source) + (degrees at: target)).
		aDictionary at: source put: (aDictionary at: source) + (force * (1 - bias) * 2).
		aDictionary at: target put: (aDictionary at: target) - (force * bias * 2) ]
]

{ #category : 'stepping' }
LmForceLayoutStepper >> isDone [

	^ stepCount >= layout iterations
]

{ #category : 'stepping' }
LmForceLayoutStepper >> placement [
	"Answer the placement of the nodes at the current step."

	| placement |
	placement := LmPlacement on: level.
	positions keysAndValuesDo: [ :node :center | placement centerAt: node put: center ].
	^ placement
]

{ #category : 'stepping' }
LmForceLayoutStepper >> run [
	"Step until the simulation is done."

	[ self isDone ] whileFalse: [ self step ]
]

{ #category : 'initialization' }
LmForceLayoutStepper >> setLayout: aForceLayout level: aLevel [

	| start |
	layout := aForceLayout.
	level := aLevel.
	start := layout initialLayout place: aLevel.
	positions := IdentityDictionary new.
	velocities := IdentityDictionary new.
	degrees := IdentityDictionary new.
	aLevel nodes do: [ :each |
		positions at: each put: (start centerOf: each).
		velocities at: each put: 0 @ 0.
		degrees at: each put: 0 ].
	layout constrainCenters: positions in: aLevel.
	aLevel connections do: [ :each |
		degrees at: each key put: (degrees at: each key) + 1.
		degrees at: each value put: (degrees at: each value) + 1 ].
	alpha := layout alpha.
	decay := layout iterations isZero
		         ifTrue: [ 1 ]
		         ifFalse: [ 1 - (0.001 raisedTo: 1 / layout iterations) ].
	stepCount := 0
]

{ #category : 'stepping' }
LmForceLayoutStepper >> step [
	"Advance the simulation by one step; do nothing once it is done."

	| forces |
	self isDone ifTrue: [ ^ self ].
	forces := IdentityDictionary new.
	level nodes do: [ :each | forces at: each put: 0 @ 0 ].
	self addRepulsionTo: forces.
	self addSpringsTo: forces.
	self addGravityTo: forces.
	layout addBoundaryForcesTo: forces at: positions in: level.
	level nodes do: [ :each |
		| velocity |
		velocity := (velocities at: each) + ((forces at: each) * alpha) * layout friction.
		velocities at: each put: velocity.
		positions at: each put: (positions at: each) + velocity ].
	layout constrainCenters: positions in: level.
	alpha := alpha * (1 - decay).
	stepCount := stepCount + 1
]

{ #category : 'stepping' }
LmForceLayoutStepper >> stepCount [

	^ stepCount
]
